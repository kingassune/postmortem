#!/usr/bin/env python3
"""Confirm every incident hash on-chain through public RPCs. Read-only, no keys.

    python3 tools/verify_incidents.py incidents.json

For each record: the transaction must exist on the stated chain, have a
successful receipt, and its block date (UTC) must equal the stated date.
Exits non-zero if any record fails.
"""
import json, sys, time, datetime, urllib.request

RPCS = {
    1: ["https://eth.drpc.org", "https://ethereum-rpc.publicnode.com", "https://eth.llamarpc.com"],
    56: ["https://bsc-rpc.publicnode.com", "https://bsc.drpc.org", "https://bsc-dataseed.binance.org"],
    137: ["https://polygon-bor-rpc.publicnode.com", "https://polygon.drpc.org"],
    43114: ["https://api.avax.network/ext/bc/C/rpc", "https://avalanche-c-chain-rpc.publicnode.com"],
    42161: ["https://arb1.arbitrum.io/rpc", "https://arbitrum-one-rpc.publicnode.com"],
    10: ["https://mainnet.optimism.io", "https://optimism-rpc.publicnode.com"],
    81457: ["https://blast.api.pocket.network"],
    8453: ["https://mainnet.base.org", "https://base-rpc.publicnode.com"],
    250: ["https://rpcapi.fantom.network", "https://fantom.drpc.org", "https://fantom-rpc.publicnode.com"],
    100: ["https://rpc.gnosischain.com", "https://gnosis-rpc.publicnode.com"],
    324: ["https://mainnet.era.zksync.io"],
    59144: ["https://rpc.linea.build"],
    25: ["https://evm.cronos.org"],
    42220: ["https://forno.celo.org"],
    1284: ["https://rpc.api.moonbeam.network"],
    5000: ["https://rpc.mantle.xyz"],
    534352: ["https://rpc.scroll.io"],
}


def call(url, method, params):
    req = urllib.request.Request(
        url,
        data=json.dumps({"jsonrpc": "2.0", "id": 1, "method": method, "params": params}).encode(),
        headers={"Content-Type": "application/json", "User-Agent": "incident-verify/1.0"},
    )
    with urllib.request.urlopen(req, timeout=20) as r:
        out = json.load(r)
    if "error" in out:
        raise RuntimeError(out["error"])
    return out["result"]


def get_json(url):
    req = urllib.request.Request(url, headers={"User-Agent": "incident-verify/1.0"})
    with urllib.request.urlopen(req, timeout=25) as r:
        return json.load(r)


def check_bitcoin(rec):
    """chainId 0 = Bitcoin mainnet. txHash is the txid as explorers display it, 0x-prefixed."""
    try:
        st = get_json("https://mempool.space/api/tx/" + rec["txHash"][2:])["status"]
    except Exception as e:
        return False, "mempool.space: " + str(e)[:80]
    if not st.get("confirmed"):
        return False, "unconfirmed"
    date = datetime.datetime.fromtimestamp(st["block_time"], datetime.timezone.utc).strftime("%Y-%m-%d")
    info = {"block": st["block_height"], "date": date, "from": None, "to": None, "status": "confirmed", "rpc": "mempool.space"}
    if date != rec["date"]:
        return False, {**info, "why": f"date mismatch, stated {rec['date']}"}
    return True, info


def check(rec):
    h, cid = rec["txHash"], rec["chainId"]
    if not (h.startswith("0x") and len(h) == 66):
        return False, "malformed hash"
    if cid == 0:
        return check_bitcoin(rec)
    seen = []
    for url in RPCS.get(cid, []) + ([rec["rpc"]] if rec.get("rpc", "").startswith("https://") and rec["rpc"] not in RPCS.get(cid, []) else []):
        try:
            tx = call(url, "eth_getTransactionByHash", [h])
            rc = None
            if not tx and rec.get("blockHint"):
                # node has pruned its hash index: find the tx inside the stated block instead
                bn = hex(rec["blockHint"])
                full = call(url, "eth_getBlockByNumber", [bn, True])
                tx = next((t for t in full["transactions"] if t["hash"].lower() == h), None)
                if tx:
                    rc = next((r for r in call(url, "eth_getBlockReceipts", [bn]) if r["transactionHash"].lower() == h), None)
            if not tx:
                seen.append(url + ": not found")
                continue
            rc = rc or call(url, "eth_getTransactionReceipt", [h])
            blk = call(url, "eth_getBlockByNumber", [tx["blockNumber"], False])
            date = datetime.datetime.fromtimestamp(int(blk["timestamp"], 16), datetime.timezone.utc).strftime("%Y-%m-%d")
            info = {"block": int(tx["blockNumber"], 16), "date": date, "from": tx["from"], "to": tx["to"],
                    "status": rc and rc.get("status"), "rpc": url}
            if not rc or rc.get("status") != "0x1":
                seen.append(url + ": no successful receipt (" + str(rc and rc.get("status")) + ")")
                continue
            if date != rec["date"]:
                return False, {**info, "why": f"date mismatch, stated {rec['date']}"}
            return True, info
        except Exception as e:  # try the next endpoint
            seen.append(f"{url}: {str(e)[:80]}")
            time.sleep(0.5)
    return False, seen or "no RPC configured for chain"


if __name__ == "__main__":
    recs = json.load(open(sys.argv[1]))
    bad = 0
    out = []
    for rec in recs:
        ok, info = check(rec)
        bad += not ok
        print(("OK   " if ok else "FAIL ") + rec["label"], json.dumps(info))
        out.append({**rec, "verified": ok, "onchain": info})
    if len(sys.argv) > 2:
        json.dump(out, open(sys.argv[2], "w"), indent=1)
    sys.exit(1 if bad else 0)
