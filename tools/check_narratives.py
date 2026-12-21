#!/usr/bin/env python3
"""Validate the source-checked event narratives in creative/narratives/.

Python 3 standard library only. It never changes a file in this repository.

Usage:
    python3 tools/check_narratives.py              # full check, all 256 rows must be accounted for
    python3 tools/check_narratives.py --partial F  # check only file(s) F, skip the coverage check
    python3 tools/check_narratives.py --names      # also list every capitalised phrase for manual review
    python3 tools/check_narratives.py --list       # also print pending, contested and discrepancy notes
    python3 tools/check_narratives.py --export-pilot=/some/dir/outside/the/repo/HISTORICAL_PILOT.json
        # after a passing check, write the three pilot records plus every narrated record in the
        # pilot's own format, for a trial archive build in a scratch copy (see creative/narratives/README.md)

Exit code 0 means every check passed. A row is accounted for when it is one of
the three records in creative/HISTORICAL_PILOT.json, a narrative record, or an
explicit pending record with a reason. A visible pending record is a valid
result; an unsourced summary is not.
"""
import base64
import collections
import datetime
import glob
import hashlib
import html
import json
import os
import re
import sys
import urllib.parse

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NARR = os.path.join(ROOT, "creative", "narratives")
SCHEMA = "postmortem-historical-narratives-v1"
FILE_STATUS = "event summaries source-checked; repository transaction linkage and artist review pending"
EVIDENCE_STATUS = ("Event summary corroborated by cited publications; "
                   "exact transaction role not independently reverified.")
PENDING_STATUS = "Event narrative pending: no reliable source confirmed in this review pass."
MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August",
          "September", "October", "November", "December"]
KINDS = {"primary", "official", "independent"}
CONF = ("high", "medium", "low")
LIMITS = {"name": (2, 70), "type": (5, 60), "summary": (120, 700), "significance": (40, 260),
          "contested": (0, 500), "archive_discrepancy": (0, 500), "supports": (15, 240),
          "label": (3, 120), "publisher": (2, 80), "pending_reason": (20, 500)}
REQUIRED = ["id", "original_row", "name", "original_label", "date", "archive_date", "network", "type",
            "summary", "significance", "fingerprint", "sources", "original_svg_sha256", "confidence",
            "contested", "archive_discrepancy", "evidence_status"]
RETIRED_KEYS = ("date", "reason", "replaced_by_row")
PENDING_REQUIRED = ["id", "original_row", "original_label", "date", "archive_date", "network",
                    "fingerprint", "original_svg_sha256", "pending", "pending_reason", "evidence_status"]

# Wording that must not appear in any narrative text.
BANNED = [
    # value / promotion language
    (r"\b(invest(?:ment)? opportunit|collectible|collectable|floor price|price target|blue[- ]chip|"
     r"will appreciate|store of value|worth owning|must[- ]have|rarity|rare piece|undervalued)", "investment-value language"),
    # operational attack detail
    (r"0x[0-9a-fA-F]{8,}", "address or hash in narrative text"),
    (r"`|\bfunction\s*\(|\(\s*\)|=>|\bselfdestruct\b|\bdelegatecall\b|\bcalldata\b|\bpayload\b|\bopcode\b|"
     r"\bbytecode\b|\bproof[- ]of[- ]concept\b|\bPoC\b|\bexploit code\b|\bshellcode\b", "operational or code-level detail"),
    (r"\b(step 1|step one|first,? the attacker|then the attacker|the attacker then|next,? the attacker)\b",
     "step-by-step attack sequence"),
    (r"\b(Mr|Mrs|Ms|Dr)\.? [A-Z]", "personal title followed by a name"),
    (r"@[A-Za-z0-9_]{2,}", "social-media handle"),
    (r"\b(allegedly stole|is a thief|are thieves|criminal mastermind)\b", "unsupported accusation wording"),
]
# Group or state attributions are only acceptable in the form "attributed by <agency type> to ...".
ATTRIBUTION_TERMS = re.compile(r"\b(Lazarus|North Korea(?:n)?|DPRK|APT\d+|TraderTraitor|BlueNoroff|Andariel)\b")
ATTRIBUTION_OK = re.compile(r"\battributed by\b[^.]{0,160}\bto\b", re.I)

# Capitalised words that are never a person's name. Extended automatically with every
# word that appears in an archive label or network name in incidents/verified.json.
ALLOW = set("""
The A An In On At After Before Later Since During About Most Some Its It This That These Those No Not
Because While When Where Which Several Many Users Funds Trading Withdrawals Deposits Customers Losses Both
Following Roughly Around Nearly Within Under Over Until Although However Subsequent Affected Approximately
Sources Reports Reporting Investigators Prosecutors Authorities Police Court Courts Developers Contributors
Team Operators Operator Founder Founders Exchange Exchanges Bridge Protocol Network Foundation Labs Finance
Governance Treasury Community Token Tokens Holders Depositors Lenders Borrowers Liquidity Providers Vault
Vaults Pool Pools Wallet Wallets Chain Mainnet Smart Contract Contracts Security Council Emergency Multisig
United States U.S. US UK Kingdom Department Justice Federal Bureau Investigation Treasury Office Foreign
Assets Control Securities Commission Commodity Futures District Attorney Southern Northern Eastern Western
New York California Japan Japanese Korea Korean South North China Chinese Hong Kong Singapore India Indian
Brazil Brazilian Vietnam Europe European Union Dutch Netherlands Germany German France French Spain Spanish
Estonia Estonian Seychelles Czech Republic Israel Israeli Canada Canadian Australia Australian Britain British
Tokyo Seoul Financial Services Agency Supervisory Authority National Police Metropolitan Interpol Europol
Internal Revenue Service Homeland Cyber Crime Center Ministry Supreme High Bankruptcy Chapter Trustee
Bitcoin Ethereum Classic Ether Tether Solana Polygon Arbitrum Optimism Avalanche Fantom Base Blast Linea
Binance BNB Smart Beacon Coinbase Circle Maker MakerDAO Dai Aave Compound Curve Convex Uniswap Chainlink
Lazarus Group Democratic People People's Republic Tornado Cash Immunefi Chainalysis Elliptic Certik CertiK
PeckShield SlowMist BlockSec Halborn OpenZeppelin Trail Bits Mandiant Reuters Bloomberg CoinDesk Cointelegraph
Block Decrypt Wikipedia Associated Press Wall Street Journal Times Guardian Forbes Verge Wired Ars Technica
Safe Gnosis Ledger Trezor MetaMask Etherscan GitHub Medium Twitter Telegram Discord Google Amazon Web Cloud
Sky Mavis Axie Infinity Jump Crypto Oasis Certora Zellic Hypernative Hexagate Seal SEAL Hypernative Cyvers
January February March April May June July August September October November December Monday Tuesday
Wednesday Thursday Friday Saturday Sunday Vyper Solidity Rust Python Layer Zero LayerZero Virtual Machine
Total Value Locked Decentralized Autonomous Organization Initial Coin Offering White Hat Black Recovery
Plan Fund Compensation Program Bug Bounty Secure Asset Users Safeguard Insurance Proposal Improvement
World Liberty Cross Stable Stablecoin Wrapped Staked Liquid Staking Restaking Dollar USD Coin Mining Pool
""".split())
# Capitalised multi-word phrases reviewed by hand and confirmed not to be a person's name.
REVIEWED_PHRASES = set()
_rp = os.path.join(NARR, "reviewed-phrases.txt")


def load_reviewed():
    if os.path.exists(_rp):
        with open(_rp, encoding="utf-8") as fh:
            for line in fh:
                line = line.strip()
                if line and not line.startswith("#"):
                    REVIEWED_PHRASES.add(line)


CAP_SEQ = re.compile(r"\b[A-Z][a-z]+(?:[- ][A-Z][a-z]+)+\b")
ROLE_NAME = re.compile(r"\b(founder|co-founder|chief executive|CEO|CTO|developer|engineer|operator|hacker|"
                       r"trader|researcher|investigator|named|called)\s+([A-Z][a-z]+)\b")


def sentences(text):
    t = re.sub(r"\b(U\.S|U\.K|approx|vs|Inc|Ltd|Co|No|St|Mt)\.", lambda m: m.group(0).replace(".", "\u2024"), text)
    t = re.sub(r"(\d)\.(\d)", "\\1\u2024\\2", t)
    return [s for s in re.split(r"(?<=[.!?])\s+", t.strip()) if s]


def name_suspects(text, vocab):
    out = []
    for m in CAP_SEQ.finditer(text):
        phrase = m.group(0)
        if phrase in REVIEWED_PHRASES:
            continue
        words = re.split(r"[- ]", phrase)
        unknown = [w for w in words if w not in vocab]
        if not unknown:
            continue
        known_run = [w for w in words if w in vocab]
        # one unknown capitalised word next to known vocabulary is usually a product name;
        # two or more unknown words in a row is the shape of a personal name.
        run = best = 0
        for w in words:
            run = run + 1 if w not in vocab else 0
            best = max(best, run)
        if best >= 2 or (len(unknown) == 1 and len(known_run) == 0):
            out.append(phrase)
    for m in ROLE_NAME.finditer(text):
        if m.group(2) not in vocab and (m.group(1) + " " + m.group(2)) not in REVIEWED_PHRASES:
            out.append(m.group(0))
    return out


def month_year(iso):
    y, m, _ = iso.split("-")
    return "%s %s" % (MONTHS[int(m) - 1], y)


def main(argv):
    partial = "--partial" in argv
    show_names = "--names" in argv
    files = [a for a in argv if not a.startswith("--")]
    export = next((a.split("=", 1)[1] for a in argv if a.startswith("--export-pilot=")), None)
    narrated = []
    load_reviewed()
    with open(os.path.join(ROOT, "incidents", "verified.json"), encoding="utf-8") as fh:
        selected = json.load(fh)["selected"]
    # verified-v1.json is the frozen original list the archive edition was built from. A narrative
    # describes either an original row (checked against v1: label, date, network, artwork digest) or a
    # row added later (checked against verified.json, no original artwork). Records are matched by
    # fingerprint, never by label. A record whose fingerprint is no longer in verified.json must say
    # explicitly, in a "retired" object, that it was retired and why.
    with open(os.path.join(ROOT, "incidents", "verified-v1.json"), encoding="utf-8") as fh:
        frozen = json.load(fh)["selected"]
    current_fps = {r["txHash"].lower()[2:] for r in selected}
    with open(os.path.join(ROOT, "creative", "HISTORICAL_PILOT.json"), encoding="utf-8") as fh:
        pilot = json.load(fh)["records"]
    with open(os.path.join(ROOT, "art", "contact-sheet-v1.html"), encoding="utf-8") as fh:
        sheet = fh.read()
    figs = re.findall(r'<figure><img[^>]+alt="[^"]*" src="data:image/svg\+xml;base64,([^"]+)"[^>]*>'
                      r'<figcaption><b>(\d+)\. ([^<]+)</b>', sheet)
    errors, warnings = [], []
    if len(selected) != 256 or len(figs) != 256 or len(frozen) != 256:
        errors.append("archive baseline is not 256 rows (verified.json %d, contact sheet %d)" % (len(selected), len(figs)))
    svg_sha = {int(n): hashlib.sha256(base64.b64decode(b)).hexdigest() for b, n, _ in figs}
    vocab = set(ALLOW)
    for r in selected + frozen:
        for w in re.findall(r"[A-Za-z][A-Za-z']+", r["label"] + " " + r["chain"]):
            vocab.add(w)
            vocab.add(w.capitalize())
    pilot_rows = {p["original_row"] for p in pilot}
    for p in pilot:
        row = selected[p["original_row"] - 1]
        if p["fingerprint"] != row["txHash"].lower()[2:] or p["fingerprint"] != frozen[p["original_row"] - 1]["txHash"].lower()[2:]:
            errors.append("pilot row %d fingerprint does not match verified.json and verified-v1.json" % p["original_row"])

    if not files:
        files = sorted(glob.glob(os.path.join(NARR, "*.json")))
    if not files:
        errors.append("no narrative files found in " + NARR)
    seen = {}
    conf_count = collections.Counter()
    pending, contested, discrepancies, low = [], [], [], []
    retired, active_rows, new_rows = [], {}, []
    n_sources = 0
    hosts = collections.Counter()
    today = datetime.date.today()

    def err(where, msg):
        errors.append("%s: %s" % (where, msg))

    def check_len(where, field, value):
        lo, hi = LIMITS[field]
        if not isinstance(value, str):
            err(where, "%s must be text" % field)
            return
        if not (lo <= len(value) <= hi):
            err(where, "%s length %d outside %d-%d" % (field, len(value), lo, hi))

    def check_text(where, field, value):
        for pat, why in BANNED:
            m = re.search(pat, value)
            if m:
                err(where, "%s contains %s: %r" % (field, why, m.group(0)))
        for m in ATTRIBUTION_TERMS.finditer(value):
            sent = [s for s in sentences(value) if m.group(0) in s.replace("\u2024", ".")]
            if not any(ATTRIBUTION_OK.search(s) for s in sent):
                err(where, "%s names %r without the form 'attributed by <agency type> to ...'" % (field, m.group(0)))
        for phrase in name_suspects(value, vocab):
            err(where, "%s has an unreviewed capitalised phrase (possible personal name): %r "
                       "(if it is not a person, add it to creative/narratives/reviewed-phrases.txt)" % (field, phrase))
        if show_names:
            for m in CAP_SEQ.finditer(value):
                print("NAMES %s %s: %s" % (where, field, m.group(0)))

    for path in files:
        fname = os.path.basename(path)
        try:
            with open(path, encoding="utf-8") as fh:
                doc = json.load(fh)
        except (OSError, ValueError) as exc:
            errors.append("%s: cannot read JSON (%s)" % (fname, exc))
            continue
        if not isinstance(doc, dict) or doc.get("schema") != SCHEMA:
            err(fname, "schema must be %r" % SCHEMA)
            continue
        if doc.get("status") != FILE_STATUS:
            err(fname, "status must be %r" % FILE_STATUS)
        for rec in doc.get("records", []):
            rown = rec.get("original_row")
            where = "%s row %s" % (fname, rown)
            if not isinstance(rown, int) or not (1 <= rown <= 256):
                err(where, "original_row must be 1-256")
                continue
            if rown in pilot_rows:
                err(where, "row is one of the three pilot records and must not be restated here")
                continue
            fpr = str(rec.get("fingerprint", "")).lower()
            if fpr in seen:
                err(where, "fingerprint already present in %s" % seen[fpr])
                continue
            seen[fpr] = fname
            if frozen[rown - 1]["txHash"].lower()[2:] == fpr:
                src, base_v1 = frozen[rown - 1], True
            elif selected[rown - 1]["txHash"].lower()[2:] == fpr:
                src, base_v1 = selected[rown - 1], False
            else:
                err(where, "fingerprint matches neither verified-v1.json nor verified.json at this row")
                continue
            is_active = fpr in current_fps
            if is_active:
                if rec.get("retired") is not None:
                    err(where, "record is marked retired but its fingerprint is still in verified.json")
                if rown in active_rows:
                    err(where, "two active records for this row (also %s)" % active_rows[rown])
                active_rows[rown] = fname
                if not base_v1:
                    new_rows.append(rown)
            else:
                ret = rec.get("retired")
                if not isinstance(ret, dict) or any(not isinstance(ret.get(k), (str, int)) or ret.get(k) == "" for k in RETIRED_KEYS):
                    err(where, "fingerprint is no longer in verified.json: the record needs an explicit retired object with %s" % (RETIRED_KEYS,))
                else:
                    check_len(where, "pending_reason", ret["reason"])
                    retired.append((rown, src["label"], ret["reason"]))
            is_pending = rec.get("pending") is True
            for f in (PENDING_REQUIRED if is_pending else REQUIRED):
                if f not in rec:
                    err(where, "missing field %s" % f)
            fp = src["txHash"].lower()[2:]
            if rec.get("id") != "H-" + fp[:16]:
                err(where, "id must be %s" % ("H-" + fp[:16]))
            if rec.get("original_label") != src["label"]:
                err(where, "original_label %r differs from the listing it describes %r" % (rec.get("original_label"), src["label"]))
            if rec.get("network") != src["chain"]:
                err(where, "network %r differs from the listing %r" % (rec.get("network"), src["chain"]))
            if rec.get("archive_date") != src["date"]:
                err(where, "archive_date %r differs from the listing %r" % (rec.get("archive_date"), src["date"]))
            if rec.get("date") != month_year(src["date"]):
                err(where, "date must be %r (month and year of the archive date)" % month_year(src["date"]))
            want_svg = svg_sha.get(rown) if base_v1 else None
            if rec.get("original_svg_sha256") != want_svg:
                err(where, "original_svg_sha256 must be %s" % ("the contact sheet digest" if base_v1 else "null (row added after the archive was frozen)"))
            if is_pending:
                if rec.get("evidence_status") != PENDING_STATUS:
                    err(where, "pending evidence_status must be %r" % PENDING_STATUS)
                check_len(where, "pending_reason", rec.get("pending_reason", ""))
                check_text(where, "pending_reason", rec.get("pending_reason", "") or "")
                for f in ("summary", "significance", "confidence"):
                    if rec.get(f):
                        err(where, "pending record must not carry %s" % f)
                pending.append((rown, src["label"], rec.get("pending_reason", "")))
                continue
            if rec.get("evidence_status") != EVIDENCE_STATUS:
                err(where, "evidence_status must be %r" % EVIDENCE_STATUS)
            if "interpretation" in rec:
                err(where, "interpretation is the artist's field and must not be written here")
            for f in ("name", "type", "summary", "significance"):
                check_len(where, f, rec.get(f, ""))
                check_text(where, f, rec.get(f, "") or "")
            for f in ("contested", "archive_discrepancy"):
                v = rec.get(f)
                if v is not None:
                    check_len(where, f, v)
                    check_text(where, f, v)
                    if not v.strip():
                        err(where, "%s must be null or a real note" % f)
            ns = len(sentences(rec.get("summary", "") or ""))
            if not (2 <= ns <= 4):
                err(where, "summary has %d sentences; 2-4 required" % ns)
            if re.search(r"\$\s?\d|\d[\d,.]*\s?(million|billion|BTC|ETH)\b", rec.get("summary", "") or "") and \
                    not re.search(r"\b(about|roughly|approximately|an estimated|estimated|around|more than|"
                                  r"nearly|at least|up to|over|some)\b", rec.get("summary", "") or "", re.I):
                err(where, "summary quotes an amount without 'about' or a similar qualifier")
            conf = rec.get("confidence")
            if conf not in CONF:
                err(where, "confidence must be one of %s" % (CONF,))
            sources = rec.get("sources")
            if not isinstance(sources, list) or not sources:
                err(where, "at least one source is required")
                sources = []
            rec_hosts, kinds, urls = set(), set(), set()
            for i, s in enumerate(sources):
                sw = "%s source %d" % (where, i + 1)
                for f in ("label", "url", "publisher", "accessed", "supports", "kind"):
                    if not isinstance(s.get(f), str) or not s.get(f).strip():
                        err(sw, "missing %s" % f)
                u = urllib.parse.urlparse(s.get("url", "") or "")
                if u.scheme != "https" or "." not in (u.netloc or ""):
                    err(sw, "url must be a full https URL")
                if s.get("url") in urls:
                    err(sw, "duplicate url")
                urls.add(s.get("url"))
                host = (u.netloc or "").lower()
                host = host[4:] if host.startswith("www.") else host
                rec_hosts.add(host)
                hosts[host] += 1
                if s.get("kind") not in KINDS:
                    err(sw, "kind must be one of %s" % sorted(KINDS))
                kinds.add(s.get("kind"))
                try:
                    d = datetime.date.fromisoformat(s.get("accessed", ""))
                    if d > today or d < datetime.date(2026, 12, 1):
                        err(sw, "accessed date %s is not within this review pass" % d)
                except ValueError:
                    err(sw, "accessed must be YYYY-MM-DD")
                for f in ("label", "publisher", "supports"):
                    if isinstance(s.get(f), str):
                        check_len(sw, f, s[f])
                        check_text(sw, f, s[f])
                n_sources += 1
            if conf == "high" and (len(rec_hosts) < 2 or not (kinds & {"primary", "official"})):
                err(where, "high confidence needs two sources on different sites, one of them primary or official")
            if conf == "medium" and len(sources) < 2 and not (kinds & {"primary", "official"}):
                err(where, "medium confidence needs two sources, or one primary or official source")
            if conf in CONF:
                if fpr in current_fps:
                    conf_count[conf] += 1
            if base_v1:
                narrated.append(rec)       # the archive edition's export: original rows only, retired included
            if not is_active:
                continue                   # retired records are counted separately and not listed below
            if conf == "low":
                low.append((rown, src["label"]))
            if rec.get("contested"):
                contested.append((rown, src["label"], rec["contested"]))
            if rec.get("archive_discrepancy"):
                discrepancies.append((rown, src["label"], rec["archive_discrepancy"]))

    missing = [n for n in range(1, 257) if n not in active_rows and n not in pilot_rows]
    if missing and not partial:
        errors.append("%d rows are neither narrated nor listed as pending: %s" % (len(missing), missing))

    print("POSTMORTEM narrative check")
    print("  files read:                 %d" % len(files))
    print("  pilot records (unchanged):  %d" % len(pilot_rows))
    print("  source-checked narratives:  %d  (high %d, medium %d, low %d)" % (
        sum(conf_count.values()), conf_count["high"], conf_count["medium"], conf_count["low"]))
    print("  pending records:            %d" % len(pending))
    print("  retired records (archive only): %d  rows %s" % (len(retired), ", ".join(str(r[0]) for r in sorted(retired))))
    print("  rows added after the freeze: %d  rows %s" % (len(new_rows), ", ".join(map(str, sorted(new_rows)))))
    print("  rows not accounted for:     %d%s" % (len(missing), " (partial run, not an error)" if partial and missing else ""))
    print("  sources cited:              %d across %d sites" % (n_sources, len(hosts)))
    print("  contested notes:            %d" % len(contested))
    print("  archive discrepancy notes:  %d" % len(discrepancies))
    if "--list" in argv:
        for title, items in (("PENDING", pending), ("CONTESTED", contested), ("ARCHIVE DISCREPANCY", discrepancies)):
            for n, label, note in sorted(items):
                print("  %s row %d %s: %s" % (title, n, label, note))
        for n, label, why in sorted(retired):
            print("  RETIRED row %d %s: %s" % (n, label, why))
        for n, label in sorted(low):
            print("  LOW row %d %s" % (n, label))
        print("  top sites: " + ", ".join("%s %d" % kv for kv in hosts.most_common(25)))
    for w in warnings:
        print("  warning: " + w)
    if errors:
        print("FAIL: %d problem(s)" % len(errors))
        for e in errors:
            print("  - " + e)
        return 1
    print("PASS: every row is narrated with sources, covered by the pilot, or visibly pending.")
    if export:
        target = os.path.abspath(export)
        if target.startswith(ROOT + os.sep) or partial:
            print("NOT EXPORTED: the export must be a full run and must be written outside the repository.")
            return 1
        with open(os.path.join(ROOT, "creative", "HISTORICAL_PILOT.json"), encoding="utf-8") as fh:
            merged = json.load(fh)
        keep = ("id", "original_row", "name", "original_label", "date", "network", "type", "summary",
                "significance", "fingerprint", "original_svg_sha256", "evidence_status")
        for rec in sorted(narrated, key=lambda r: r["original_row"]):
            out = {k: rec[k] for k in keep}
            out["sources"] = [{"label": s["label"], "url": s["url"]} for s in rec["sources"]]
            merged["records"].append(out)
        with open(target, "w", encoding="utf-8") as fh:
            json.dump(merged, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
        print("Exported %d records (3 pilot + %d narrated) to %s" % (len(merged["records"]), len(narrated), target))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
