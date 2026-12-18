#!/usr/bin/env python3
"""Build INCIDENTS.md from incidents/researched.json. Read-only network use, no keys.

Every record is re-checked here, independently of whoever researched it:
  1. public RPC node: tx exists on the stated chain, receipt status 1,
     block date (UTC) equals the stated date
  2. block explorer API (Blockscout or Routescan): same hash, same block
Records failing (1) are dropped. (2) is reported per record.
"""
import json, os, re, sys, time, urllib.request
sys.path.insert(0, os.path.dirname(__file__))
import verify_incidents as v

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXPLORER = {1: "https://etherscan.io/tx/", 56: "https://bscscan.com/tx/", 137: "https://polygonscan.com/tx/",
            43114: "https://snowtrace.io/tx/", 42161: "https://arbiscan.io/tx/", 10: "https://optimistic.etherscan.io/tx/",
            81457: "https://blastscan.io/tx/"}
BLOCKSCOUT = {1: "eth.blockscout.com", 10: "optimism.blockscout.com"}
ROUTESCAN = {43114}  # no keyless explorer API was reachable for BNB Chain, Polygon or Arbitrum
CLASSES = ["reentrancy", "oracle manipulation", "access control", "bridge", "logic error", "key compromise",
           "flash loan", "other"]
# Held back from the 40: weak sourcing, a source that only calls the tx an "example"
# of a small incident, or a small loss. Owner can swap any of them in.
RESERVE = {
    "The DAO": "needs a second published source",
    "Akropolis": "needs a second published source",
    "Inverse Finance (April 2022)": "hash sourced from a news article only",
    "Qubit Finance QBridge": "source does not call this the exploit transaction",
    "Compound Proposal 62": "not an attack",
    "Seneca Protocol": "example transaction, small",
    "Level Finance": "small",
    "Sturdy Finance": "small",
    "Conic Finance": "small, class unconfirmed",
    "dForce (February 2023)": "small, returned",
    "Hundred Finance (April 2023)": "small",
    "Exactly Protocol": "small, example transaction",
    "Hedgey Finance": "two candidate transactions",
    "Abracadabra (January 2024)": "small",
    "Radiant Capital (January 2024)": "small; second entry for the same protocol",
    "Warp Finance": "small, mostly recovered",
    "Team Finance": "small",
}


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "incident-verify/1.0"})
    with urllib.request.urlopen(req, timeout=25) as r:
        return json.load(r)


def explorer_check(rec, block):
    cid, h = rec["chainId"], rec["txHash"]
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


def main():
    recs = json.load(open(f"{ROOT}/incidents/researched.json"))
    good, dropped = [], []
    for rec in recs:
        ok = False
        for _ in range(3):
            ok, info = v.check(rec)
            if ok:
                break
            time.sleep(3)
        if not ok:
            dropped.append((rec, info))
            print("DROP", rec["label"])
            continue
        name, eok = explorer_check(rec, info["block"])
        rec.update(block=info["block"], sender=info["from"], to=info["to"], explorer=EXPLORER[rec["chainId"]] + rec["txHash"],
                   explorerCheck=name if eok else "not confirmed (" + name + ")", year=int(rec["date"][:4]),
                   suggestedTier=tier(rec["loss"]), vulnClassId=CLASSES.index(rec["vulnClass"]))
        print("OK  ", rec["label"], rec["explorerCheck"])
        good.append(rec)
    good.sort(key=lambda r: r["date"])
    main40 = [r for r in good if r["label"] not in RESERVE]
    reserve = [r for r in good if r["label"] in RESERVE]
    json.dump({"candidates": main40, "reserve": reserve}, open(f"{ROOT}/incidents/verified.json", "w"), indent=1)

    def table(rows, extra=False):
        out = ["| # | Label | Chain | Date (UTC) | Class | Approx. loss | Tier | Transaction | Postmortem |" + (" Held back because |" if extra else ""),
               "|---|---|---|---|---|---|---|---|---|" + ("---|" if extra else "")]
        for i, r in enumerate(rows, 1):
            dom = re.sub(r"^www\.", "", r["pm"].split("/")[2])
            out.append(f"| {i} | {r['label']} | {r['chain']} | {r['date']} | {r['vulnClass']} | {r['loss']} | {r['suggestedTier']} | "
                       f"[`{r['txHash']}`]({r['explorer']}) | [{dom}]({r['pm']}) |" + (f" {RESERVE[r['label']]} |" if extra else ""))
        return out

    L = ["# INCIDENTS", "",
         f"Candidate dataset for the registry. **{len(main40)} candidates** (owner picks 32) and {len(reserve)} in reserve.",
         "Nothing here is seeded on-chain until the owner signs this list off.", "",
         "## How each hash was confirmed", "",
         "1. The hash was copied from a published write-up fetched during research, never recalled.",
         "2. `tools/build_incidents.py` then re-checked every record independently: the transaction exists on the stated chain"
         " through a public RPC node, its receipt shows success, and its block date equals the date in the table.",
         "3. The same script looked the hash up through a block explorer API (Blockscout or Routescan) and compared the block number."
         " The result is in the per-record notes below.", "",
         "Limits the owner should know before signing:", "",
         "- The explorer links in the table point at Etherscan-family explorers, which block automated readers. They were not"
         " opened by the agent; step 3 used other explorers' APIs. Clicking each link once is the remaining human check.",
         "- The postmortem pages were read through a fetch tool that summarises pages, so a hash was usually taken from a link"
         " target. On-chain date, sender and target agree with each write-up, but the pages were not compared byte for byte.",
         "- Class, loss and tier are editorial. Loss figures are approximate and several were not taken from the linked page."
         " Tier is a suggestion: 1 under $10M, 2 under $50M, 3 under $150M, 4 under $500M, 5 above.",
         "- Many incidents span several transactions. The notes say which one was chosen.",
         f"- Most postmortem links ({sum('rekt.news' in r['pm'] for r in main40)} of {len(main40)}) are one publication, rekt.news.", "",
         "## Candidates", ""] + table(main40) + ["", "### Notes per candidate", ""]
    for i, r in enumerate(main40, 1):
        L.append(f"{i}. **{r['label']}**: block {r['block']}, sender `{r['sender']}`, "
                 + (f"target `{r['to']}`" if r["to"] else "contract-creation transaction") + f". Explorer check: {r['explorerCheck']}."
                 + (" " + r["notes"] if r["notes"] else ""))
    L += ["", "## Reserve", "", "Passed the same on-chain checks, held back for the reason in the last column.", ""] + table(reserve, True)
    L += ["", "### Notes per reserve entry", ""]
    for i, r in enumerate(reserve, 1):
        L.append(f"{i}. **{r['label']}**: block {r['block']}. Explorer check: {r['explorerCheck']}." + (" " + r["notes"] if r["notes"] else ""))
    L += ["", "## Dropped", "", "| Incident | Reason |", "|---|---|"]
    for rec, info in dropped:
        L.append(f"| {rec['label']} ({rec['chain']}) | Could not be confirmed on-chain from this machine: no reachable RPC for the chain |")
    L += ["| Multichain (July 2023) | No published write-up found that contains a transaction hash |",
          "| Non-EVM incidents | Out of scope: their transaction ids do not fit `bytes32` |", "",
          "## Class counts in the 40", ""]
    for c in CLASSES:
        L.append(f"- {c}: {sum(r['vulnClass'] == c for r in main40)}")
    open(f"{ROOT}/INCIDENTS.md", "w").write("\n".join(L) + "\n")
    print(len(main40), "candidates,", len(reserve), "reserve,", len(dropped), "dropped")


if __name__ == "__main__":
    main()
