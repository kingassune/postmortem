#!/usr/bin/env python3
"""Build INCIDENTS.md from incidents/researched.json. Read-only network use, no keys.

Every record is re-checked here, independently of whoever researched it:
  1. public RPC node: tx exists on the stated chain, receipt status 1,
     block date (UTC) equals the stated date
  2. block explorer API (Blockscout, Routescan, or Blockstream for Bitcoin): same hash, same block
Records failing (1) are dropped. (2) is reported per record.
"""
import json, os, re, sys, time, urllib.request
sys.path.insert(0, os.path.dirname(__file__))
import verify_incidents as v

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXPLORER = {0: "https://mempool.space/tx/", 1: "https://etherscan.io/tx/", 56: "https://bscscan.com/tx/", 137: "https://polygonscan.com/tx/",
            43114: "https://snowtrace.io/tx/", 42161: "https://arbiscan.io/tx/", 10: "https://optimistic.etherscan.io/tx/",
            81457: "https://blastscan.io/tx/"}
BLOCKSCOUT = {1: "eth.blockscout.com", 10: "optimism.blockscout.com"}
ROUTESCAN = {43114}  # no keyless explorer API was reachable for BNB Chain, Polygon or Arbitrum
CLASSES = ["reentrancy", "oracle manipulation", "access control", "bridge", "logic error", "key compromise",
           "flash loan", "other"]
# Selection rule set by the owner on 2026-12-18: take incidents off the rekt.news
# leaderboard, in its order, plus historical hacks that predate that publication.
PICK = 32
HISTORICAL = ["Mt. Gox (March 2011)", "The DAO", "Bitfinex (August 2016)", "Parity Multisig Wallet (July 2017)",
              "Parity Wallet Library Freeze", "Binance (May 2019)", "bZx (February 2020)", "Lendf.Me"]
# Leaderboard amounts that disagree with the publication's own article; the article figure is used for ordering.
AMOUNT_FIX = {"WOOFi": 8.75, "Nesa Bridge": 0.237, "KuCoin Hot Wallets": 150}
# Verified, but a user-wallet drain, a phishing of one person, or not the incident's own transaction.
# Kept out of the selection; the owner can move any of them in.
HOLD = {"Atomic Wallet", "Maker Vault Phishing (August 2024)", "bZx (November 2021)"}


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "incident-verify/1.0"})
    with urllib.request.urlopen(req, timeout=25) as r:
        return json.load(r)


def explorer_check(rec, block):
    cid, h = rec["chainId"], rec["txHash"]
    if cid == 0:
        for attempt in range(4):
            try:
                st = get("https://blockstream.info/api/tx/" + h[2:])["status"]
                return ("Blockstream", st.get("block_height") == block)
            except Exception as e:
                err = str(e)[:60]
                time.sleep(3)
        return ("unreachable: " + err, False)
    if cid not in BLOCKSCOUT and cid not in ROUTESCAN:
        return ("no keyless explorer API for this chain; RPC nodes only", False)
    for attempt in range(8):
        try:
            if cid in BLOCKSCOUT:
                j = get(f"https://{BLOCKSCOUT[cid]}/api/v2/transactions/{h}")
                return ("Blockscout", j.get("hash", "").lower() == h and (j.get("block_number") or j.get("block")) == block)
            j = get(f"https://api.routescan.io/v2/network/mainnet/evm/{cid}/etherscan/api?module=proxy&action=eth_getTransactionByHash&txhash={h}")
            r = j.get("result") or {}
            return ("Routescan", r.get("hash", "").lower() == h and int(r.get("blockNumber", "0x0"), 16) == block)
        except Exception as e:
            err = str(e)[:60]
            time.sleep(4)
    return ("unreachable: " + err, False)


def tier(loss):
    m = re.search(r"\$([\d.,]+)\s*([KMB])", loss)
    x = float(m.group(1).replace(",", "")) * {"K": 1e-3, "M": 1, "B": 1e3}[m.group(2)]
    return 1 if x < 10 else 2 if x < 50 else 3 if x < 150 else 4 if x < 500 else 5


def tier_m(x):
    return 1 if x < 10 else 2 if x < 50 else 3 if x < 150 else 4 if x < 500 else 5


def main():
    recs = json.load(open(f"{ROOT}/incidents/researched.json"))
    rekt = json.load(open(f"{ROOT}/incidents/rekt_leaderboard.json"))
    cache = {}
    if os.path.exists(f"{ROOT}/incidents/verified.json") and "--recheck" not in sys.argv:
        old = json.load(open(f"{ROOT}/incidents/verified.json"))
        cache = {r["txHash"]: r for k in old for r in old[k]}
    good, dropped = [], []
    for rec in recs:
        c = cache.get(rec["txHash"])
        if c and c["date"] == rec["date"] and c["chainId"] == rec["chainId"]:
            info = {"block": c["block"], "from": c["sender"], "to": c["to"]}
            name, eok = c["explorerCheck"], not c["explorerCheck"].startswith("not confirmed")
            if not eok and "unreachable" in name:
                name, eok = explorer_check(rec, info["block"])
        else:
            ok = False
            for _ in range(3):
                ok, info = v.check(rec)
                if ok:
                    break
                time.sleep(3)
            if not ok:
                dropped.append(rec)
                print("DROP", rec["label"])
                continue
            name, eok = explorer_check(rec, info["block"])
        rk = rekt.get(rec["label"])
        amt = AMOUNT_FIX.get(rec["label"], rk[1]) if rk else None
        rec.update(block=info["block"], sender=info["from"], to=info["to"], explorer=EXPLORER[rec["chainId"]] + (rec["txHash"][2:] if rec["chainId"] == 0 else rec["txHash"]),
                   explorerCheck=name if eok or name.startswith("not confirmed") else "not confirmed (" + name + ")",
                   year=int(rec["date"][:4]), vulnClassId=CLASSES.index(rec["vulnClass"]),
                   rektRank=rk[0] if rk else None, rektAmountM=amt, rektUrl="https://rekt.news/" + rk[2] if rk else None,
                   suggestedTier=tier_m(amt) if rk else tier(rec["loss"]))
        print("OK  ", rec["label"], rec["explorerCheck"][:40])
        good.append(rec)
    hist = sorted([r for r in good if r["label"] in HISTORICAL], key=lambda r: r["date"])
    ranked = sorted([r for r in good if r["rektRank"] and r["label"] not in HOLD], key=lambda r: (-r["rektAmountM"], r["rektRank"]))
    other = sorted([r for r in good if r["label"] in HOLD], key=lambda r: -r["rektAmountM"])
    n = PICK - len(hist)
    picked, reserve = hist + ranked[:n], ranked[n:] + other
    json.dump({"selected": picked, "reserve": reserve}, open(f"{ROOT}/incidents/verified.json", "w"), indent=1)

    def money(r):
        return ("$%.4gM" % r["rektAmountM"] if r["rektAmountM"] < 1000 else "$%.3gB" % (r["rektAmountM"] / 1000)) if r["rektRank"] else r["loss"]

    def table(rows, start=0):
        out = ["| # | Label | Chain | Date (UTC) | Class | Loss | Tier | rekt rank | Transaction | Write-up |",
               "|---|---|---|---|---|---|---|---|---|---|"]
        for i, r in enumerate(rows, 1):
            links = (f"[rekt]({r['rektUrl']})" if r["rektUrl"] else "")
            if not r["rektUrl"] or r["pm"].rstrip("/").split("/")[-1] != r["rektUrl"].split("/")[-1]:
                dom = re.sub(r"^www\.", "", r["pm"].split("/")[2])
                links += (", " if links else "") + f"[{dom}]({r['pm']})"
            out.append(f"| {start + i} | {r['label']} | {r['chain']} | {r['date']} | {r['vulnClass']} | {money(r)} | {r['suggestedTier']} | "
                       f"{r['rektRank'] or 'historical'} | [`{r['txHash'][2:] if r['chainId'] == 0 else r['txHash']}`]({r['explorer']}) | {links} |")
        return out

    def notes(rows, start=0):
        return [f"{start + i}. **{r['label']}**: block {r['block']}, "
                + ("Bitcoin transaction" if r["chainId"] == 0 else f"sender `{r['sender']}`, " + (f"target `{r['to']}`" if r["to"] else "contract-creation transaction"))
                + f". Explorer check: {r['explorerCheck']}."
                + (" " + r["notes"] if r["notes"] else "") for i, r in enumerate(rows, 1)]

    nx = sum(not r["explorerCheck"].startswith("not confirmed") for r in good)
    L = ["# INCIDENTS", "",
         f"Dataset for the registry: **{len(picked)} selected**, {len(reserve)} in reserve.",
         "Nothing here is seeded on-chain until the owner signs this list off.", "",
         "## Selection rule", "",
         "Set by the owner on 2026-12-18: use the incidents on the [rekt.news leaderboard](https://rekt.news/leaderboard/), plus historical hacks, including exchange drains and Bitcoin-era incidents.", "",
         f"- {len(hist)} historical incidents that predate the leaderboard.",
         f"- The top {n} leaderboard entries, by loss, that are on an EVM chain or Bitcoin and have a transaction confirmed as described below.",
         "- Bitcoin entries use chain id 0 (Bitcoin has none) and the transaction id as explorers display it.",
         "- Leaderboard entries skipped on the way down are listed under *Leaderboard entries not used*.",
         "- Loss and tier use the leaderboard figure. Tier: 1 under $10M, 2 under $50M, 3 under $150M, 4 under $500M, 5 above.", "",
         "## How each hash was confirmed", "",
         "1. The hash was copied from a published write-up fetched during research.",
         "2. `tools/build_incidents.py` re-checked every record independently: the transaction exists on the stated chain"
         " through a public RPC node, its receipt shows success, and its block date equals the date in the table."
         " Bitcoin transactions are confirmed on mempool.space instead.",
         "3. The same script looked the hash up through a block explorer API (Blockscout, Routescan, or Blockstream for Bitcoin) and compared the block number.", "",
         "Limits the owner should know before signing:", "",
         f"- Step 3 succeeded for {nx} of the {len(good)} records. The rest are on chains where no keyless explorer API was reachable,"
         " or hit explorer API errors, and rest on step 2 alone. Each record's note says which.",
         "- The transaction links point at Etherscan-family explorers, which block automated readers. The agent did not open them."
         " Clicking each link once is the remaining human check.",
         "- Write-ups were read through a fetch tool that summarises pages, so a hash was usually taken from a link target."
         " On-chain date, sender and target agree with each write-up, but pages were not compared byte for byte.",
         "- Research agents typed three hashes (The DAO, Akropolis, Poly Network) into searches from recall before finding them"
         " in a fetched page. All three were then found in a source and confirmed on-chain.",
         "- Class is editorial. Many incidents span several transactions; the notes say which one was chosen.", "",
         "## Selected", "", "### Historical", ""] + table(hist) + ["", "### From the leaderboard", ""] + table(ranked[:n], len(hist))
    L += ["", "### Notes per selected incident", ""] + notes(picked)
    L += ["", "## Reserve", "", "Passed the same checks. Next in leaderboard order first, then the held entries explained under *Leaderboard entries not used*.", ""] + table(reserve) + ["", "### Notes per reserve entry", ""] + notes(reserve)
    skip = f"{ROOT}/incidents/leaderboard_skipped.md"
    L += ["", "## Leaderboard entries not used", ""] + (open(skip).read().rstrip().split("\n") if os.path.exists(skip) else ["(pending)"])
    L += ["", "## Class counts in the selection", ""] + [f"- {c}: {sum(r['vulnClass'] == c for r in picked)}" for c in CLASSES]
    L += ["", "## Tier counts in the selection", ""] + [f"- tier {t}: {sum(r['suggestedTier'] == t for r in picked)}" for t in range(1, 6)]
    open(f"{ROOT}/INCIDENTS.md", "w").write("\n".join(L) + "\n")
    print(len(picked), "selected,", len(reserve), "reserve,", len(dropped), "dropped;", "cutoff:", ranked[n - 1]["label"], "| next:", ranked[n]["label"])


if __name__ == "__main__":
    main()
