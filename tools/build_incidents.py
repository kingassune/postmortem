#!/usr/bin/env python3
"""Build INCIDENTS.md and incidents/verified.json from incidents/researched.json.

Read-only network use, no keys. Every record is re-checked here, independently
of whoever researched it:
  1. public RPC node: tx exists on the stated chain, receipt status 1, block
     date (UTC) equals the stated date. Bitcoin (chain id 0): mempool.space.
  2. block explorer API where a keyless one exists (Blockscout, Routescan,
     Blockstream): same hash, same block.
Records failing (1) are dropped. (2) is reported per record.

    python3 tools/build_incidents.py            # reuse earlier results
    python3 tools/build_incidents.py --recheck  # verify everything again
"""
import json, os, re, sys, time, urllib.request
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0, os.path.dirname(__file__))
import verify_incidents as v

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOSS_NOTE = (
    "The figure and the tier mean money actually taken, valued at the time of the event, before any later return, refund or"
    " recovery. They are not the headline value of tokens minted or moved that could not be sold, not the amount at risk, and"
    " not the loss left after a return. Where the owner's 2026-12-21 corrections changed a figure, the table shows the corrected"
    " one and the original in brackets as \"listed\", and the record carries `listedAmountM` and `amountNote`. A row whose funds"
    " were frozen, not stolen (Parity Wallet Library Freeze), is tiered by the amount frozen. A row with no amount (King of the"
    " Ether Throne) is tiered 1. The tier is this archive's estimate, not a verdict.")
PICK = 256  # incidents; x 8 editions = 2,048 tokens. Owner decision, 2026-12-18.
EXPLORER = {0: "https://mempool.space/tx/", 1: "https://etherscan.io/tx/", 10: "https://optimistic.etherscan.io/tx/",
            25: "https://cronoscan.com/tx/", 30: "https://rootstock.blockscout.com/tx/", 56: "https://bscscan.com/tx/",
            100: "https://gnosisscan.io/tx/", 122: "https://explorer.fuse.io/tx/", 137: "https://polygonscan.com/tx/",
            146: "https://sonicscan.org/tx/", 239: "https://explorer.tac.build/tx/", 250: "https://ftmscan.com/tx/",
            295: "https://hashscan.io/mainnet/transaction/", 324: "https://explorer.zksync.io/tx/",
            369: "https://scan.pulsechain.com/tx/", 8453: "https://basescan.org/tx/", 33139: "https://apescan.io/tx/",
            34443: "https://explorer.mode.network/tx/", 42161: "https://arbiscan.io/tx/", 43114: "https://snowtrace.io/tx/",
            59144: "https://lineascan.build/tx/", 81457: "https://blastscan.io/tx/"}
BLOCKSCOUT = {1: "eth.blockscout.com", 10: "optimism.blockscout.com", 8453: "base.blockscout.com", 100: "gnosis.blockscout.com"}
ROUTESCAN = {43114}
CLASSES = ["reentrancy", "oracle manipulation", "access control", "bridge", "logic error", "key compromise",
           "flash loan", "other"]
# Leaderboard amounts that disagree with the publication's own article; the corrected figure sets order and tier.
AMOUNT_FIX = {"WOOFi": 8.75, "Nesa Bridge": 0.237, "KuCoin Hot Wallets": 150}


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "incident-verify/1.0"})
    with urllib.request.urlopen(req, timeout=25) as r:
        return json.load(r)


def explorer_check(rec, block):
    cid, h = rec["chainId"], rec["txHash"]
    if cid != 0 and cid not in BLOCKSCOUT and cid not in ROUTESCAN:
        return "not confirmed (no keyless explorer API for this chain; RPC nodes only)"
    err = ""
    for attempt in range(5):
        try:
            if cid == 0:
                ok, name = get("https://blockstream.info/api/tx/" + h[2:])["status"].get("block_height") == block, "Blockstream"
            elif cid in BLOCKSCOUT:
                j = get(f"https://{BLOCKSCOUT[cid]}/api/v2/transactions/{h}")
                ok, name = j.get("hash", "").lower() == h and (j.get("block_number") or j.get("block")) == block, "Blockscout"
            else:
                j = get(f"https://api.routescan.io/v2/network/mainnet/evm/{cid}/etherscan/api?module=proxy&action=eth_getTransactionByHash&txhash={h}")
                r = j.get("result") or {}
                ok, name = r.get("hash", "").lower() == h and int(r.get("blockNumber", "0x0"), 16) == block, "Routescan"
            return name if ok else f"not confirmed ({name} disagrees)"
        except Exception as e:
            err = str(e)[:50]
            time.sleep(3 + attempt * 2)
    return f"not confirmed (explorer unreachable: {err})"


def tier_m(x):
    # thresholds chosen so the 256 spread across all five densities // OWNER DECISION
    return 1 if x < 3 else 2 if x < 10 else 3 if x < 40 else 4 if x < 150 else 5


def amount_m(rec):
    if rec["label"] in AMOUNT_FIX:
        return AMOUNT_FIX[rec["label"]]
    if rec.get("rektAmountM"):
        return float(rec["rektAmountM"])
    m = re.search(r"\$([\d.,]+)\s*([KMB])", rec.get("loss", ""))
    return float(m.group(1).replace(",", "")) * {"K": 1e-3, "M": 1, "B": 1e3}[m.group(2)] if m else 0.0


def process(rec, cache):
    c = cache.get(rec["txHash"])
    if c and c["date"] == rec["date"] and c["chainId"] == rec["chainId"]:
        info = {"block": c["block"], "from": c["sender"], "to": c["to"]}
        name = c["explorerCheck"]
        if "unreachable" in name:
            name = explorer_check(rec, info["block"])
    else:
        ok, info = False, None
        for attempt in range(4):
            ok, info = v.check(rec)
            if ok:
                break
            time.sleep(4 + attempt * 4)
        if not ok:
            return None, info
        name = explorer_check(rec, info["block"])
    amt = amount_m(rec)
    link = EXPLORER.get(rec["chainId"], "https://blockscan.com/tx/") + (rec["txHash"][2:] if rec["chainId"] == 0 else rec["txHash"])
    rec = dict(rec, chain={"Avalanche C-Chain": "Avalanche"}.get(rec["chain"], rec["chain"]))
    out = dict(rec, block=info["block"], sender=info["from"], to=info["to"], explorer=link, explorerCheck=name,
               year=int(rec["date"][:4]), vulnClassId=CLASSES.index(rec["vulnClass"]), amountM=amt, suggestedTier=tier_m(amt),
               rektUrl="https://rekt.news/" + rec["slug"] if rec.get("slug") else None)
    return out, None


def money(r):
    a = r["amountM"]
    if not r["rektRank"] and r.get("loss"):
        return r["loss"]
    return fmt_m(a) + (" (listed %s)" % fmt_m(r["listedAmountM"]) if r.get("listedAmountM") is not None and r["listedAmountM"] != a else "")


def fmt_m(a):
    return "$%.3gB" % (a / 1000) if a >= 1000 else "$%.4gM" % a if a >= 1 else "$%.0fK" % (a * 1000)


def table(rows, start=0):
    out = ["| # | Label | Chain | Date (UTC) | Class | Loss | Tier | rekt rank | Transaction | Write-up |",
           "|---|---|---|---|---|---|---|---|---|---|"]
    for i, r in enumerate(rows, 1):
        links = f"[rekt]({r['rektUrl']})" if r["rektUrl"] else ""
        if not r["rektUrl"] or r["pm"].rstrip("/").split("/")[-1] != r["rektUrl"].split("/")[-1]:
            dom = re.sub(r"^www\.", "", r["pm"].split("/")[2])
            links += (", " if links else "") + f"[{dom}]({r['pm']})"
        h = r["txHash"][2:] if r["chainId"] == 0 else r["txHash"]
        out.append(f"| {start + i} | {r['label']} | {r['chain']} | {r['date']} | {r['vulnClass']} | {money(r)} | {r['suggestedTier']} | "
                   f"{r['rektRank'] or 'historical'} | [`{h[:10]}...{h[-8:]}`]({r['explorer']}) | {links} |")
    return out


def notes(rows, start=0):
    out = []
    for i, r in enumerate(rows, 1):
        who = "Bitcoin transaction" if r["chainId"] == 0 else f"sender `{r['sender']}`, " + (f"target `{r['to']}`" if r["to"] else "contract-creation transaction")
        out.append(f"{start + i}. **{r['label']}**: `{r['txHash'][2:] if r['chainId'] == 0 else r['txHash']}`, block {r['block']}, {who}. "
                   f"Explorer check: {r['explorerCheck']}." + (" " + r["notes"] if r["notes"] else ""))
    return out


def main():
    if os.path.exists(f"{ROOT}/incidents/verified-v1.json") and "--overwrite-corrections" not in sys.argv:
        sys.exit("incidents/verified.json carries hand-reviewed corrections this script would undo. "
                 "Edit that file instead, or pass --overwrite-corrections.")
    recs = json.load(open(f"{ROOT}/incidents/researched.json"))
    cache = {}
    vp = f"{ROOT}/incidents/verified.json"
    if os.path.exists(vp) and "--recheck" not in sys.argv:
        old = json.load(open(vp))
        cache = {r["txHash"]: r for k in old if isinstance(old[k], list) for r in old[k]}
    with ThreadPoolExecutor(max_workers=6) as ex:
        results = list(ex.map(lambda r: process(r, cache), recs))
    good = [g for g, _ in results if g]
    failed = [(rec, why) for rec, (g, why) in zip(recs, results) if not g]
    for rec, why in failed:
        print("FAIL", rec["label"], str(why)[:160])

    hist = sorted([r for r in good if not r["rektRank"]], key=lambda r: r["date"])
    ranked = sorted([r for r in good if r["rektRank"]], key=lambda r: (-r["amountM"], r["rektRank"]))
    n = max(0, PICK - len(hist))
    picked, reserve = hist + ranked[:n], ranked[n:]
    json.dump({"selected": picked, "reserve": reserve, "failed": [dict(r, why=str(w)[:300]) for r, w in failed]},
              open(vp, "w"), indent=1)

    nx = sum(not r["explorerCheck"].startswith("not confirmed") for r in good)
    dropped = json.load(open(f"{ROOT}/incidents/research_dropped.json")) if os.path.exists(f"{ROOT}/incidents/research_dropped.json") else []
    chains = {}
    for r in picked:
        chains[r["chain"]] = chains.get(r["chain"], 0) + 1
    L = ["# INCIDENTS", "",
         f"Dataset for the registry: **{len(picked)} selected** (target {PICK}), {len(reserve)} in reserve.",
         "Each incident gets 8 editions, so the selection maps to token ids `incident * 8 + edition` in the order below.", "",
         "## Selection rule", "",
         "Set by the owner on 2026-12-18: every incident off the [rekt.news leaderboard](https://rekt.news/leaderboard/) that can be"
         " tied to a confirmed transaction, plus historical hacks, including exchange drains and Bitcoin-era incidents; at least 256 in all.", "",
         f"- {len(hist)} historical incidents that are not on the leaderboard, in date order.",
         f"- {min(n, len(ranked))} leaderboard incidents in order of loss.",
         "- Chains: any EVM chain, and Bitcoin (chain id 0, transaction id as explorers display it).",
         "- Loss and tier follow the rule in \"What the loss figure means\" below. Tier: 1 under $3M, 2 under $10M, 3 under $40M, 4 under $150M, 5 above.", "",
         "## What the loss figure means", "",
         LOSS_NOTE, "",
         "## How each transaction was confirmed", "",
         "1. The hash was copied from a published write-up fetched during research (the rekt.news article for leaderboard entries).",
         "2. `tools/build_incidents.py` re-checked every record independently: the transaction exists on the stated chain through"
         " a public RPC node, its receipt shows success, and its block date equals the date in the table."
         " Bitcoin transactions are confirmed on mempool.space instead.",
         "3. Where a keyless block explorer API exists (Blockscout, Routescan, Blockstream) the same script compared the block number there.", "",
         "Limits the owner should know before signing:", "",
         f"- Step 3 succeeded for {nx} of the {len(good)} records. The rest rest on step 2 alone; each record's note says which.",
         "- The transaction links point at explorers that mostly block automated readers. The agent did not open them."
         " Clicking a sample is the remaining human check.",
         "- Write-ups were read through a fetch tool that summarises pages, so a hash was usually taken from a link target,"
         " and the pages were not compared byte for byte.",
         "- Class is editorial and was a first pass for most leaderboard entries.",
         "- Many incidents span several transactions, and for some the article links only a setup step, an example, a minor leg"
         " or a fund movement after the fact. The per-record notes say which transaction was used; read them for anything you care about.",
         "- A few leaderboard dates are a year off from the article and the chain; those records use the on-chain date.", "",
         "## Selected", "", "### Historical", ""] + table(hist) + ["", "### From the leaderboard", ""] + table(ranked[:n], len(hist))
    L += ["", "## Reserve", "", "Passed the same checks; next in leaderboard order." if reserve else "None.", ""] + (table(reserve) if reserve else [])
    L += ["", "## Notes per selected incident", ""] + notes(picked)
    if reserve:
        L += ["", "## Notes per reserve entry", ""] + notes(reserve)
    if failed:
        L += ["", "## Researched but failed the independent re-check", "", "| Incident | Chain | Why |", "|---|---|---|"]
        L += [f"| {r['label']} | {r['chain']} | {re.sub(r'[|`]', ' ', str(w))[:140]} |" for r, w in failed]
    L += ["", "## Leaderboard entries and historical candidates that could not be used", "",
          "| rekt rank | Entry | Reason |", "|---|---|---|"]
    for d in sorted(dropped, key=lambda d: d.get("rektRank") or 9999):
        L.append(f"| {d.get('rektRank') or 'historical'} | {d.get('label') or d.get('slug')} | {re.sub(r'[|]', ' ', d.get('reason_if_dropped') or '')[:220]} |")
    skip = f"{ROOT}/incidents/leaderboard_skipped.md"
    if os.path.exists(skip):
        L += ["", "### From the first research rounds", ""] + open(skip).read().rstrip().split("\n")
    L += ["", "## Counts in the selection", "", "By class:", ""] + [f"- {c}: {sum(r['vulnClass'] == c for r in picked)}" for c in CLASSES]
    L += ["", "By tier:", ""] + [f"- tier {t}: {sum(r['suggestedTier'] == t for r in picked)}" for t in range(1, 6)]
    L += ["", "By chain:", ""] + [f"- {c}: {k}" for c, k in sorted(chains.items(), key=lambda x: -x[1])]
    open(f"{ROOT}/INCIDENTS.md", "w").write("\n".join(L) + "\n")
    print(f"{len(good)} verified, {len(failed)} failed; {len(picked)} selected, {len(reserve)} reserve")


if __name__ == "__main__":
    main()
