#!/usr/bin/env python3
"""Build the data and vendored files that the public site (site/) reads.

    python3 tools/build_site_data.py           # write site/data/* and site/vendor/*
    python3 tools/build_site_data.py --check   # exit 1 if any written file is out of date

Inputs (never modified):
    incidents/verified.json            "selected": the 256 incidents in token order (the site's labels)
    incidents/verified-v1.json         the frozen original list; narratives record its labels
    creative/narratives/batch-*.json   proposed, source-backed event records
    creative/HISTORICAL_PILOT.json     three pilot records (rows 18, 19, 21)
    creative/review/ledger.json        independent check ledger (optional)
    art/reference/rawglitch2.js        the drawing, copied byte for byte
    mint/config.js                     chain id and token address, copied byte for byte
    mint/viem.bundle.js                wallet / RPC library, copied byte for byte

Outputs:
    site/data/incidents.json   one array, one record per line
    site/data/meta.json        counts, the ledger's own scope note, input digests
    site/vendor/rawglitch.js, site/vendor/config.js, site/vendor/viem.bundle.js

Narratives are matched to incidents by fingerprint (the transaction hash), never by label. A narrative whose
fingerprint is no longer in verified.json belongs to a row that was replaced; it must carry an explicit
"retired" object and is counted in meta.json, kept for the archive edition and not shown on the site.

Python 3 standard library only. Output is deterministic: the same inputs give the same
bytes (no timestamps, fixed key order). The script stops with an error if any incident has
neither a narrative nor an explicit pending record, or if a narrative or ledger entry does
not match the incident it claims to describe.
"""
import glob
import hashlib
import json
import os
import re
import sys
from urllib.parse import urlparse

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SITE = os.path.join(ROOT, "site")
EXPECTED = 256
EDITIONS = 8
CONFIDENCE = ("high", "medium", "low")
SOURCE_KINDS = ("primary", "official", "independent")
COPIES = (
    ("art/reference/rawglitch2.js", "vendor/rawglitch.js"),
    ("mint/config.js", "vendor/config.js"),
    ("mint/viem.bundle.js", "vendor/viem.bundle.js"),
)


class BuildError(Exception):
    pass


def rel(path):
    return os.path.join(ROOT, path)


def read_bytes(path):
    with open(rel(path), "rb") as fh:
        return fh.read()


def load(path):
    return json.loads(read_bytes(path).decode("utf-8"))


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def web_url(value, where):
    """Only plain http(s) links reach the page."""
    parsed = urlparse(value if isinstance(value, str) else "")
    if parsed.scheme not in ("http", "https") or not parsed.netloc:
        raise BuildError("%s: not an http(s) link: %r" % (where, value))
    return value


def text(value, where, required=True):
    if value is None and not required:
        return None
    if not isinstance(value, str) or not value.strip():
        raise BuildError("%s: missing text" % where)
    return " ".join(value.split())


def publisher_of(source, where):
    name = source.get("publisher")
    if isinstance(name, str) and name.strip():
        return name.strip()
    host = urlparse(source["url"]).netloc.lower()
    return host[4:] if host.startswith("www.") else host


def build_sources(raw, where):
    if not isinstance(raw, list) or not raw:
        raise BuildError("%s: a narrated record needs at least one source" % where)
    out = []
    for n, src in enumerate(raw):
        at = "%s source %d" % (where, n + 1)
        item = {
            "label": text(src.get("label"), at + " label"),
            "url": web_url(src.get("url"), at),
            "publisher": publisher_of(src, at),
        }
        kind = src.get("kind")
        if kind is not None:
            if kind not in SOURCE_KINDS:
                raise BuildError("%s: unknown kind %r" % (at, kind))
            item["kind"] = kind
        if src.get("accessed"):
            item["accessed"] = text(src["accessed"], at + " accessed")
        if src.get("supports"):
            item["supports"] = text(src["supports"], at + " supports")
        out.append(item)
    return out


def load_narratives():
    """fingerprint (64 hex, no 0x) -> (narrative record, origin, is_pilot)."""
    found = {}

    def add(rec, origin, pilot):
        fp = str(rec.get("fingerprint", "")).lower()
        if not re.fullmatch(r"[0-9a-f]{64}", fp):
            raise BuildError("%s: record %r has no valid fingerprint" % (origin, rec.get("id")))
        if fp in found:
            raise BuildError("%s: fingerprint %s is narrated twice (also in %s)" % (origin, fp[:16], found[fp][1]))
        found[fp] = (rec, origin, pilot)

    files = sorted(glob.glob(rel("creative/narratives/batch-*.json")))
    for path in files:
        origin = os.path.relpath(path, ROOT)
        for rec in load(origin)["records"]:
            add(rec, origin, False)
    pilot = "creative/HISTORICAL_PILOT.json"
    if os.path.exists(rel(pilot)):
        for rec in load(pilot)["records"]:
            add(rec, pilot, True)
    return found, [os.path.relpath(p, ROOT) for p in files] + ([pilot] if os.path.exists(rel(pilot)) else [])


def load_ledger():
    path = "creative/review/ledger.json"
    if not os.path.exists(rel(path)):
        return None, None
    ledger = load(path)
    by_id = {}
    for rec in ledger.get("records", []):
        by_id[rec["id"]] = rec
    return ledger, by_id


def build():
    selected = load("incidents/verified.json")["selected"]
    if len(selected) != EXPECTED:
        raise BuildError("incidents/verified.json: expected %d selected incidents, found %d" % (EXPECTED, len(selected)))
    frozen = load("incidents/verified-v1.json")["selected"]
    if len(frozen) != EXPECTED:
        raise BuildError("incidents/verified-v1.json: expected %d incidents, found %d" % (EXPECTED, len(frozen)))
    frozen_by_fp = {r["txHash"].lower()[2:]: r for r in frozen}
    narratives, narrative_files = load_narratives()
    ledger, ledger_by_id = load_ledger()

    records, missing, used = [], [], set()
    counts = {"narrated": 0, "pending": 0, "pilot": 0, "contested": 0, "discrepancy": 0,
              "confidence": {k: 0 for k in CONFIDENCE}, "sources": 0}
    for i, inc in enumerate(selected):
        where = "incident %d (%s)" % (i, inc.get("label"))
        tx = str(inc.get("txHash", "")).lower()
        if not re.fullmatch(r"0x[0-9a-f]{64}", tx):
            raise BuildError("%s: bad transaction hash" % where)
        date = str(inc.get("date", ""))
        if not re.fullmatch(r"\d{4}-\d{2}-\d{2}", date) or int(date[:4]) != inc.get("year"):
            raise BuildError("%s: date %r does not agree with year %r" % (where, date, inc.get("year")))
        rec = {
            "i": i,
            "label": text(inc.get("label"), where + " label"),
            "date": date,
            "year": inc["year"],
            "chain": text(inc.get("chain"), where + " chain"),
            "chainId": inc["chainId"],
            "cls": text(inc.get("vulnClass"), where + " class"),
            "clsId": inc["vulnClassId"],
            "tier": inc["suggestedTier"],
            "amountM": inc["amountM"],
            "amountNote": text(inc.get("amountNote"), where + " amountNote", required=False),
            "txHash": tx,
            "explorer": web_url(inc.get("explorer"), where + " explorer"),
        }
        if re.search(r"\bfrozen\b", str(inc.get("loss", "")), re.I):
            rec["frozen"] = True              # funds locked, not stolen: the page must say so

        entry = narratives.get(tx[2:])
        if entry is None:
            missing.append(where)
            records.append(rec)
            continue
        nar, origin, is_pilot = entry
        used.add(tx[2:])
        at = "%s in %s" % (where, origin)
        if nar.get("original_row") != i + 1:
            raise BuildError("%s: narrative row %r does not match archive row %d" % (at, nar.get("original_row"), i + 1))
        # the narrative records the label of the listing it was written against: the frozen original
        # list for an original row, the current list for a row added later. The site shows the current label.
        base = frozen_by_fp.get(tx[2:], inc)
        if nar.get("original_label") != base["label"]:
            raise BuildError("%s: narrative label %r does not match the listing it describes (%r)"
                             % (at, nar.get("original_label"), base["label"]))
        if nar.get("retired") is not None:
            raise BuildError("%s: record is marked retired but its fingerprint is still in verified.json" % at)

        if nar.get("pending") is True:
            rec["pending"] = text(nar.get("pending_reason"), at + " pending_reason")
            counts["pending"] += 1
            records.append(rec)
            continue

        rec["name"] = text(nar.get("name"), at + " name")
        rec["type"] = text(nar.get("type"), at + " type")
        rec["dateText"] = text(nar.get("date"), at + " date")
        rec["summary"] = text(nar.get("summary"), at + " summary")
        rec["significance"] = text(nar.get("significance"), at + " significance")
        rec["sources"] = build_sources(nar.get("sources"), at)
        counts["sources"] += len(rec["sources"])
        confidence = nar.get("confidence")
        if confidence is None and is_pilot:
            rec["confidence"] = None          # pilot records were written before the rating existed
        elif confidence in CONFIDENCE:
            rec["confidence"] = confidence
            counts["confidence"][confidence] += 1
        else:
            raise BuildError("%s: confidence must be one of %s" % (at, ", ".join(CONFIDENCE)))
        rec["contested"] = text(nar.get("contested"), at + " contested", required=False)
        rec["discrepancy"] = text(nar.get("archive_discrepancy"), at + " archive_discrepancy", required=False)
        rec["evidenceStatus"] = text(nar.get("evidence_status"), at + " evidence_status")
        if is_pilot:
            rec["pilot"] = True
            counts["pilot"] += 1
        counts["narrated"] += 1
        counts["contested"] += 1 if rec["contested"] else 0
        counts["discrepancy"] += 1 if rec["discrepancy"] else 0
        records.append(rec)

    if missing:
        raise BuildError("%d incident(s) have neither a narrative nor a pending record:\n  %s"
                         % (len(missing), "\n  ".join(missing)))
    retired = []
    for fp in sorted(set(narratives) - used):
        rec_, origin, _ = narratives[fp]
        ret = rec_.get("retired")
        if (isinstance(ret, dict) and fp in frozen_by_fp and rec_.get("original_label") == frozen_by_fp[fp]["label"]
                and all(ret.get(k) not in (None, "") for k in ("date", "reason", "replaced_by_row"))):
            retired.append({"row": rec_["original_row"], "label": rec_["original_label"], "id": rec_.get("id"),
                            "replacedByRow": ret["replaced_by_row"], "reason": text(ret["reason"], origin + " retired reason")})
            used.add(fp)
    retired.sort(key=lambda r: r["row"])
    counts["retired"] = len(retired)
    stray = sorted(set(narratives) - used)
    if stray:
        raise BuildError("%d narrative record(s) match no selected incident: %s"
                         % (len(stray), ", ".join(fp[:16] for fp in stray)))

    meta = {
        "schema": "postmortem-site-data-v1",
        "incidents": EXPECTED,
        "editions": EDITIONS,
        "counts": counts,
        "retired": retired,
        "ledger": None,
        "inputs": {},
    }
    if ledger is not None:
        dispositions = ledger.get("disposition_values", [])
        relationships = ledger.get("relationship_values", [])
        tally = {"disposition": {k: 0 for k in dispositions}, "relationship": {k: 0 for k in relationships}}
        for rec in records:
            led = ledger_by_id.get(rec["i"])
            where = "ledger record %d" % rec["i"]
            if led is None:
                raise BuildError("%s: missing from creative/review/ledger.json" % where)
            if str(led.get("reference", "")).lower() != rec["txHash"]:
                raise BuildError("%s: reference does not match the incident's transaction hash" % where)
            relationship = led.get("relationship") or {}
            if led.get("disposition") not in dispositions or relationship.get("value") not in relationships:
                raise BuildError("%s: unknown disposition or relationship value" % where)
            rec["verification"] = {
                "disposition": led["disposition"],
                "reason": text(led.get("reason"), where + " reason"),
                "relationship": relationship["value"],
                "roleChecked": relationship.get("role_claim_checked") is True,
            }
            tally["disposition"][led["disposition"]] += 1
            tally["relationship"][relationship["value"]] += 1
        runs = ledger.get("runs") or [{}]
        meta["ledger"] = {
            "covers": text(ledger.get("disposition_covers"), "ledger disposition_covers"),
            "lastRun": runs[-1].get("finished_at"),
            "toolVersion": ledger.get("tool_version"),
            "counts": tally,
        }

    for path in ["incidents/verified.json", "incidents/verified-v1.json"] + narrative_files + (["creative/review/ledger.json"] if ledger is not None else []) \
            + [src for src, _ in COPIES]:
        meta["inputs"][path] = sha256(read_bytes(path))

    lines = [json.dumps(r, ensure_ascii=False, separators=(",", ":")) for r in records]
    outputs = {
        "data/incidents.json": ("[\n" + ",\n".join(lines) + "\n]\n").encode("utf-8"),
        "data/meta.json": (json.dumps(meta, ensure_ascii=False, indent=1) + "\n").encode("utf-8"),
    }
    for src, dst in COPIES:
        outputs[dst] = read_bytes(src)
    return outputs, counts, meta


def main(argv):
    check = "--check" in argv
    if [a for a in argv if a != "--check"]:
        print(__doc__)
        return 2
    try:
        outputs, counts, meta = build()
    except BuildError as exc:
        print("build_site_data: FAILED\n  %s" % exc, file=sys.stderr)
        return 1
    stale = []
    for name in sorted(outputs):
        path = os.path.join(SITE, name)
        current = None
        if os.path.exists(path):
            with open(path, "rb") as fh:
                current = fh.read()
        if current == outputs[name]:
            continue
        stale.append(name)
        if not check:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as fh:
                fh.write(outputs[name])
    ledger = meta["ledger"]
    print("incidents: %d  narrated: %d (pilot %d)  pending: %d  sources: %d"
          % (EXPECTED, counts["narrated"], counts["pilot"], counts["pending"], counts["sources"]))
    print("retired narratives (archive only, not on the site): %d  rows %s"
          % (counts["retired"], ", ".join(str(r["row"]) for r in meta["retired"])))
    print("confidence: %s  contested: %d  archive discrepancy: %d"
          % (counts["confidence"], counts["contested"], counts["discrepancy"]))
    print("ledger: %s" % (ledger["counts"]["disposition"] if ledger else "not present, verification omitted"))
    if check:
        if stale:
            print("OUT OF DATE: %s" % ", ".join("site/" + s for s in stale), file=sys.stderr)
            return 1
        print("site data is up to date")
    else:
        print("wrote: %s" % (", ".join("site/" + s for s in stale) if stale else "nothing (already up to date)"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
