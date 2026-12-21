#!/usr/bin/env python3
"""Independent check of the 256 archive references, and the review ledger.

Read-only network use. No keys, no transactions, standard library only.
This tool does not import the listing pipeline, does not read its cache and
does not trust the block / sender / to fields in incidents/verified.json:
it reads only label, chain, chainId, date, txHash and the cited source link
from that file, fetches everything else itself, and then compares.

What it records for every record
  chain layer     the reference is looked up on the stated network through at
                  least two sources run by different operators (public RPC
                  nodes, block explorer APIs; for Bitcoin two Esplora
                  explorers). Recorded: found or not, execution status, block,
                  block time, sender, recipient, which endpoint answered and
                  whether the sources agree. The block date (UTC) is compared
                  with the listed date; tolerance is plus or minus one day and
                  any non-zero difference is written down.
  archive layer   the proposed art edition is rebuilt (twice, into separate
                  folders) and for every record the fingerprint is compared
                  with the list, the original artwork digest is recomputed and
                  the eight plate digests are recorded.
  registry layer  (optional) each record stored in the Base Sepolia registry
                  is read back and compared with the list.
  relationship    a separate field, NOT part of the disposition. The cited
                  source page is fetched and searched for the full reference.
                  A reviewer may add findings by hand in
                  creative/review/reviewer_findings.json. Everything else stays
                  "not reviewed".

Disposition is exactly one of: approved / correction required / unresolved.
"approved" covers the mechanical layers only: the reference exists on that
network, on that date, executed, two independent sources agree, and the
archive carries the same reference. It says nothing about what role the
transaction played in the event.

Usage (from the repository root)
  python3 tools/independent_check.py --archive-dir A --archive-dir-2 B
  python3 tools/independent_check.py --node /path/to/node   # builds A and B itself
  python3 tools/independent_check.py --verify               # re-fetch live, report differences, write nothing
  python3 tools/independent_check.py --verify --record      # same, and append the run to the ledger
  python3 tools/independent_check.py --only 0,17,40         # limit to some ids (ledger not written)
  python3 tools/independent_check.py --render-only          # rewrite LEDGER.md from ledger.json

Responses are cached in .review-cache/ (ignored by git) so a run can be
resumed. --refresh ignores the cache. An existing ledger is never silently
replaced: when a value changes, the earlier value moves into the record's
history with the run that replaced it.
"""
import argparse, base64, datetime, hashlib, json, os, re, shutil, subprocess, sys, tempfile, threading, time
import urllib.error, urllib.parse, urllib.request
from concurrent.futures import ThreadPoolExecutor

TOOL_VERSION = "1.0.0"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.path.join(ROOT, ".review-cache")
REVIEW = os.path.join(ROOT, "creative", "review")
LEDGER_JSON = os.path.join(REVIEW, "ledger.json")
LEDGER_MD = os.path.join(REVIEW, "LEDGER.md")
FINDINGS = os.path.join(REVIEW, "reviewer_findings.json")
UA = "postmortem-independent-check/" + TOOL_VERSION
DATE_TOLERANCE_DAYS = 1
CONTACT_SHEET_BLOB = "4f538fc8734bfd7c9adbf1acb4a67f7968ae7639"
REGISTRY = {"network": "Base Sepolia", "chainId": 84532, "rpc": "https://sepolia.base.org",
            "address": "0x07cc6C9678D4558989fb4EaE97f5312F4aF6893F"}
DISPOSITIONS = ("approved", "correction required", "unresolved")
RELATIONSHIPS = ("corroborated", "plausible from on-chain data", "unconfirmed", "not reviewed")

# Sources per network: (kind, url, operator). Two sources count as independent
# only when their operators differ. Order is the order tried; for networks
# with several RPC nodes the RPC order is rotated per record to spread load.
RPC, BS, RS, ESP, HMN = "rpc", "blockscout", "routescan", "esplora", "hedera-mirror"
SOURCES = {
    0: [(ESP, "https://mempool.space/api", "mempool.space"), (ESP, "https://blockstream.info/api", "Blockstream")],
    1: [(BS, "https://eth.blockscout.com", "Blockscout"), (RS, "1", "Routescan"), (RPC, "https://eth.drpc.org", "dRPC"),
        (RPC, "https://mainnet.gateway.tenderly.co", "Tenderly"), (RPC, "https://rpc.mevblocker.io", "MEV Blocker"),
        (RPC, "https://cloudflare-eth.com", "Cloudflare"), (RPC, "https://rpc.flashbots.net", "Flashbots"),
        (RPC, "https://eth.api.pocket.network", "Pocket Network"), (RPC, "https://ethereum-rpc.publicnode.com", "PublicNode")],
    10: [(BS, "https://optimism.blockscout.com", "Blockscout"), (RPC, "https://mainnet.optimism.io", "OP Labs"),
         (RPC, "https://optimism.gateway.tenderly.co", "Tenderly"), (RPC, "https://optimism.drpc.org", "dRPC")],
    25: [(RPC, "https://evm.cronos.org", "Cronos Labs"), (RPC, "https://cronos.drpc.org", "dRPC"),
         (RPC, "https://cronos-evm-rpc.publicnode.com", "PublicNode"), (BS, "https://cronos.blockscout.com", "Blockscout")],
    30: [(BS, "https://rootstock.blockscout.com", "Blockscout"), (RPC, "https://public-node.rsk.co", "RootstockLabs"),
         (RPC, "https://rootstock.drpc.org", "dRPC")],
    56: [(RPC, "https://bsc-dataseed.binance.org", "BNB Chain"), (RPC, "https://bsc.drpc.org", "dRPC"),
         (RPC, "https://bsc.api.pocket.network", "Pocket Network"), (RPC, "https://bsc.blockrazor.xyz", "BlockRazor"),
         (RPC, "https://bsc-rpc.publicnode.com", "PublicNode")],
    100: [(BS, "https://gnosis.blockscout.com", "Blockscout"), (RPC, "https://rpc.gnosischain.com", "Gnosis"),
          (RPC, "https://gnosis-rpc.publicnode.com", "PublicNode"), (RPC, "https://gnosis.drpc.org", "dRPC")],
    122: [(RPC, "https://rpc.fuse.io", "Fuse"), (BS, "https://explorer.fuse.io", "Fuse"),
          (RPC, "https://fuse.drpc.org", "dRPC"), (RPC, "https://fuse-rpc.publicnode.com", "PublicNode")],
    137: [(BS, "https://polygon.blockscout.com", "Blockscout"), (RPC, "https://polygon.drpc.org", "dRPC"),
          (RPC, "https://polygon.gateway.tenderly.co", "Tenderly"), (RPC, "https://poly.api.pocket.network", "Pocket Network"),
          (RPC, "https://polygon-bor-rpc.publicnode.com", "PublicNode")],
    146: [(RPC, "https://rpc.soniclabs.com", "Sonic Labs"), (RPC, "https://sonic.drpc.org", "dRPC"),
          (RPC, "https://sonic.gateway.tenderly.co", "Tenderly"), (RPC, "https://sonic-rpc.publicnode.com", "PublicNode")],
    239: [(RPC, "https://rpc.tac.build", "TAC"), (BS, "https://explorer.tac.build", "TAC"),
          (RPC, "https://tac.drpc.org", "dRPC"), (RPC, "https://rpc.ankr.com/tac", "Ankr")],
    250: [(RPC, "https://rpcapi.fantom.network", "Fantom Foundation"), (RPC, "https://fantom.drpc.org", "dRPC"),
          (RPC, "https://fantom.rpc.thirdweb.com", "thirdweb"), (RPC, "https://fantom.api.pocket.network", "Pocket Network")],
    295: [(RPC, "https://mainnet.hashio.io/api", "Hashgraph"), (RPC, "https://hedera.linkpool.pro", "LinkPool"),
          (HMN, "https://mainnet.mirrornode.hedera.com", "Hashgraph"), (RPC, "https://295.rpc.thirdweb.com", "thirdweb")],
    324: [(RPC, "https://mainnet.era.zksync.io", "Matter Labs"), (BS, "https://zksync.blockscout.com", "Blockscout"),
          (RPC, "https://zksync.drpc.org", "dRPC"), (RPC, "https://zksync-era-rpc.publicnode.com", "PublicNode")],
    369: [(RPC, "https://rpc.pulsechain.com", "PulseChain"), (RPC, "https://pulsechain-rpc.publicnode.com", "PublicNode"),
          (BS, "https://api.scan.pulsechain.com", "PulseChain")],
    8453: [(RPC, "https://mainnet.base.org", "Base"), (BS, "https://base.blockscout.com", "Blockscout"),
           (RPC, "https://base.drpc.org", "dRPC"), (RPC, "https://base.gateway.tenderly.co", "Tenderly"),
           (RPC, "https://base-rpc.publicnode.com", "PublicNode")],
    33139: [(RPC, "https://rpc.apechain.com", "ApeChain"), (RPC, "https://apechain.drpc.org", "dRPC"),
             (BS, "https://apechain.calderaexplorer.xyz", "Caldera")],
    34443: [(RPC, "https://mainnet.mode.network", "Mode"), (RPC, "https://mode.drpc.org", "dRPC"),
            (BS, "https://explorer.mode.network", "Mode")],
    42161: [(RPC, "https://arb1.arbitrum.io/rpc", "Offchain Labs"), (BS, "https://arbitrum.blockscout.com", "Blockscout"),
            (RPC, "https://arbitrum.drpc.org", "dRPC"), (RPC, "https://arbitrum.gateway.tenderly.co", "Tenderly"),
            (RPC, "https://arbitrum-one-rpc.publicnode.com", "PublicNode")],
    43114: [(RPC, "https://api.avax.network/ext/bc/C/rpc", "Ava Labs"), (RS, "43114", "Routescan"),
            (RPC, "https://avalanche.gateway.tenderly.co", "Tenderly"), (RPC, "https://avax.api.pocket.network", "Pocket Network"),
            (RPC, "https://avalanche.drpc.org", "dRPC"), (RPC, "https://avalanche-c-chain-rpc.publicnode.com", "PublicNode")],
    59144: [(RPC, "https://rpc.linea.build", "Linea"), (RPC, "https://linea.drpc.org", "dRPC"),
            (RPC, "https://linea.gateway.tenderly.co", "Tenderly"), (RPC, "https://linea-rpc.publicnode.com", "PublicNode")],
    81457: [(RPC, "https://blast.api.pocket.network", "Pocket Network"), (RPC, "https://rpc.blast.io", "Blast"),
            (BS, "https://blast.blockscout.com", "Blockscout"), (RPC, "https://blast.rpc.thirdweb.com", "thirdweb")],
}
HOST_INTERVAL = {"eth.drpc.org": 1.2, "rekt.news": 1.5, "bitcointalk.org": 3.0, "api.routescan.io": 0.8,
                 "mempool.space": 1.0, "blockstream.info": 1.0, "eth.blockscout.com": 0.6}
DEFAULT_INTERVAL = 0.5

_locks, _next_at, _glock = {}, {}, threading.Lock()
OPTS = argparse.Namespace(refresh=False, write_cache=True, retries=4)


class SourceError(Exception):
    pass


def now_iso():
    return datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _throttle(host):
    with _glock:
        lock = _locks.setdefault(host, threading.Lock())
    with lock:
        wait = _next_at.get(host, 0) - time.time()
        if wait > 0:
            time.sleep(wait)
        _next_at[host] = time.time() + HOST_INTERVAL.get(host, DEFAULT_INTERVAL)


def http(url, payload=None, accept_404=False, timeout=45, binary=False):
    """GET or POST with a per-host rate limit, retries with backoff and an on-disk cache.
    Returns (http_status, body, fetched_at). Only complete answers are cached."""
    body = json.dumps(payload, sort_keys=True).encode() if payload is not None else None
    key = hashlib.sha256((url + "\n").encode() + (body or b"")).hexdigest()
    path = os.path.join(CACHE, "http", key[:2], key + ".json")
    if not OPTS.refresh and os.path.exists(path):
        with open(path) as f:
            c = json.load(f)
        return c["status"], (base64.b64decode(c["body_b64"]) if binary else c["body"]), c["fetched_at"]
    host = urllib.parse.urlsplit(url).netloc
    last = ""
    for attempt in range(OPTS.retries):
        _throttle(host)
        headers = {"User-Agent": UA, "Accept": "*/*"}
        if body is not None:
            headers["Content-Type"] = "application/json"
        try:
            with urllib.request.urlopen(urllib.request.Request(url, data=body, headers=headers), timeout=timeout) as r:
                status, raw = r.status, r.read()
        except urllib.error.HTTPError as e:
            status, raw = e.code, e.read()
            if not (status == 404 and accept_404):
                last = f"HTTP {status}"
                if status in (400, 401, 403, 404, 405, 410):
                    break
                time.sleep(3 * 2 ** attempt)
                continue
        except Exception as e:  # timeouts, DNS, TLS, resets
            last = type(e).__name__ + ": " + str(e)[:80]
            time.sleep(3 * 2 ** attempt)
            continue
        fetched = now_iso()
        if payload is not None:  # JSON-RPC: an error object is not an answer, do not cache it
            try:
                j = json.loads(raw)
            except Exception:
                last = "non-JSON reply"
                time.sleep(3 * 2 ** attempt)
                continue
            if "error" in j or "result" not in j:
                last = "rpc error: " + json.dumps(j.get("error", j))[:100]
                time.sleep(3 * 2 ** attempt)
                continue
        cacheable = payload is None or j.get("result") is not None  # an empty RPC answer may be transient: ask again next time
        if OPTS.write_cache and cacheable:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            rec = {"url": url, "request": payload, "status": status, "fetched_at": fetched}
            if binary:
                rec["body_b64"] = base64.b64encode(raw).decode()
            else:
                rec["body"] = raw.decode("utf-8", "replace")
            tmp = path + ".%d.tmp" % threading.get_ident()
            with open(tmp, "w") as f:
                json.dump(rec, f)
            os.replace(tmp, path)
        return status, (raw if binary else raw.decode("utf-8", "replace")), fetched
    raise SourceError(last or "no answer")


def rpc_call(url, method, params):
    _, body, at = http(url, {"jsonrpc": "2.0", "id": 1, "method": method, "params": params})
    return json.loads(body)["result"], at


def routescan_call(cid, method, params):
    names = {"eth_getTransactionByHash": "txhash", "eth_getTransactionReceipt": "txhash", "eth_getBlockByNumber": "tag"}
    q = f"module=proxy&action={method}"
    if method in names:
        q += f"&{names[method]}={params[0]}"
    if method == "eth_getBlockByNumber":
        q += "&boolean=false"
    _, body, at = http(f"https://api.routescan.io/v2/network/mainnet/evm/{cid}/etherscan/api?{q}")
    j = json.loads(body)
    if "result" not in j or j.get("status") == "0" or isinstance(j["result"], str) and not j["result"].startswith("0x"):
        raise SourceError("routescan: " + body[:100])
    return j["result"], at


def low(x):
    return x.lower() if isinstance(x, str) else None


def evm_lookup(call, h, cid, hint=None, check_id=True):
    """The three standard reads. `call` is an RPC-shaped function. `hint` is a block number used only
    to locate a transaction on a node that no longer serves lookups by hash; the node's own block
    contents then have to contain the hash."""
    if check_id:
        got, _ = call("eth_chainId", [])
        if int(got, 16) != cid:
            raise SourceError(f"endpoint reports chain id {int(got, 16)}, expected {cid}")
    tx, at = call("eth_getTransactionByHash", [h])
    located = None
    if not tx and hint is not None:
        full, at = call("eth_getBlockByNumber", [hex(hint), True])
        if not full:
            return {"found": False, "checked_at": at, "note": "endpoint returned no transaction for this hash and does not serve the hinted block either"}
        tx = next((t for t in full.get("transactions", []) if isinstance(t, dict) and low(t.get("hash")) == h), None)
        located = "by reading the block named in the listing (the node does not serve lookups by hash); the node's block contains this hash"
    if not tx:
        return {"found": False, "checked_at": at, "note": "endpoint returned no transaction for this hash"
                + (" and the hinted block does not contain it" if hint is not None else "")}
    if low(tx.get("hash")) != h:
        raise SourceError("endpoint returned a different hash")
    if tx.get("blockNumber") is None:
        return {"found": False, "checked_at": at, "note": "transaction is pending, not in a block"}
    rc, _ = call("eth_getTransactionReceipt", [h])
    if not rc and located:
        try:
            rc = next((r for r in call("eth_getBlockReceipts", [tx["blockNumber"]])[0] or [] if low(r.get("transactionHash")) == h), None)
        except SourceError:
            rc = None
    blk, _ = call("eth_getBlockByNumber", [tx["blockNumber"], False])
    if not blk:
        raise SourceError("block not returned")
    if tx.get("blockHash") and blk.get("hash") and low(tx["blockHash"]) != low(blk["hash"]):
        raise SourceError("block hash of transaction and block differ")
    if not rc:
        status = "unknown (endpoint returned no receipt)"
    elif rc.get("status") is None:
        status = "unknown (receipt has no status field; the block predates status receipts)"
    else:
        status = "success" if int(rc["status"], 16) == 1 else "failed"
    out = {"found": True, "checked_at": at, "status": status, "block": int(tx["blockNumber"], 16),
           "block_hash": low(blk.get("hash")), "timestamp": int(blk["timestamp"], 16),
           "from": low(tx.get("from")), "to": low(tx.get("to"))}
    if located:
        out["located"] = located
    return out


def iso_to_epoch(s):
    s = re.sub(r"\.\d+", "", s).replace("Z", "+00:00")
    return int(datetime.datetime.fromisoformat(s).timestamp())


def blockscout_lookup(base, h):
    status, body, at = http(f"{base}/api/v2/transactions/{h}", accept_404=True)
    if status == 404:
        try:  # a 404 only means "not found" if the explorer API itself is alive at this address
            s2, b2, _ = http(f"{base}/api/v2/stats")
            json.loads(b2)
        except (SourceError, ValueError):
            raise SourceError("explorer API not available at this address (404)")
        return {"found": False, "checked_at": at, "note": "explorer answered 404 for this hash"}
    try:
        j = json.loads(body)
    except ValueError:
        raise SourceError("explorer returned a non-JSON page")
    if low(j.get("hash")) != h:
        raise SourceError("explorer returned a different or no hash")
    block = j.get("block_number", j.get("block"))
    if block is None or not j.get("timestamp"):
        return {"found": False, "checked_at": at, "note": "explorer shows the transaction without a block"}
    st = {"ok": "success", "error": "failed"}.get(j.get("status"), f"unknown (explorer status: {j.get('status')})")
    to = j.get("to") or {}
    out = {"found": True, "checked_at": at, "status": st, "block": int(block), "block_hash": None,
           "timestamp": iso_to_epoch(j["timestamp"]), "from": low((j.get("from") or {}).get("hash")), "to": low(to.get("hash"))}
    if to.get("name") and to.get("is_verified"):
        out["to_contract_name"] = str(to["name"])[:60]
    return out


def hedera_lookup(base, h):
    status, body, at = http(f"{base}/api/v1/contracts/results/{h}", accept_404=True)
    if status == 404:
        return {"found": False, "checked_at": at, "note": "mirror node answered 404 for this hash"}
    j = json.loads(body)
    if low(j.get("hash")) != h:
        raise SourceError("mirror node returned a different or no hash")
    st = "success" if j.get("status") == "0x1" else "failed" if j.get("status") == "0x0" else "unknown"
    blk_ts = None
    if j.get("block_hash"):
        s2, b2, _ = http(f"{base}/api/v1/blocks/{j['block_number']}", accept_404=True)
        if s2 == 200:
            blk_ts = int(float(json.loads(b2)["timestamp"]["from"]))
    frm = low(j.get("from"))
    if frm and frm.startswith("0x000000000000000000000000"):  # account-number form; ask for the account's EVM address
        s3, b3, _ = http(f"{base}/api/v1/accounts/{frm}?transactions=false", accept_404=True)
        if s3 == 200:
            frm = low(json.loads(b3).get("evm_address")) or frm
    return {"found": True, "checked_at": at, "status": st, "block": int(j["block_number"]),
            "block_hash": low(j.get("block_hash", ""))[:66] or None,
            "timestamp": blk_ts if blk_ts is not None else int(float(j["timestamp"])),
            "from": frm, "to": low(j.get("to"))}


def esplora_lookup(base, h):
    txid = h[2:]
    status, body, at = http(f"{base}/tx/{txid}", accept_404=True)
    if status == 404 or (status == 200 and not body.lstrip().startswith("{")):
        return {"found": False, "checked_at": at, "note": "explorer does not know this transaction id"}
    j = json.loads(body)
    if low(j.get("txid")) != txid:
        raise SourceError("explorer returned a different transaction id")
    st = j.get("status") or {}
    if not st.get("confirmed"):
        return {"found": False, "checked_at": at, "note": "transaction is unconfirmed"}
    return {"found": True, "checked_at": at, "status": "confirmed (Bitcoin transactions in a block have no failed state)",
            "block": st["block_height"], "block_hash": low(st.get("block_hash")), "timestamp": st["block_time"],
            "from": None, "to": None, "inputs": len(j.get("vin", [])), "outputs": len(j.get("vout", [])),
            "total_output_sats": sum(o.get("value", 0) for o in j.get("vout", [])), "fee_sats": j.get("fee")}


def lookup(kind, url, cid, h, hint=None):
    if kind == RPC:
        return evm_lookup(lambda m, p: rpc_call(url, m, p), h, cid, hint)
    if kind == RS:
        return evm_lookup(lambda m, p: routescan_call(cid, m, p), h, cid, check_id=False)
    if kind == BS:
        return blockscout_lookup(url, h)
    if kind == HMN:
        return hedera_lookup(url, h)
    if kind == ESP:
        return esplora_lookup(url, h)
    raise ValueError(kind)


def endpoint_name(kind, url, cid):
    return f"https://api.routescan.io (network {cid})" if kind == RS else url


AGREE_FIELDS = ("block", "timestamp", "from", "to", "block_hash", "inputs", "outputs", "total_output_sats")


def enough(found):
    """Two operators have returned the transaction and at least one of them reported an execution status."""
    return len({f["operator"] for f in found}) >= 2 and any(not f["status"].startswith("unknown") for f in found)


def chain_check(idx, rec):
    """Query sources until two with different operators have returned the transaction."""
    cid, h = rec["chainId"], rec["txHash"].lower()
    srcs = list(SOURCES.get(cid, []))
    rpcs = [s for s in srcs if s[0] == RPC]
    if len(rpcs) > 2:  # rotate the RPC nodes, keep the positions of the other kinds
        k = idx % len(rpcs)
        rot = iter(rpcs[k:] + rpcs[:k])
        srcs = [next(rot) if s[0] == RPC else s for s in srcs]
    attempts, found = [], []
    for kind, url, operator in srcs:
        a = {"endpoint": endpoint_name(kind, url, cid), "kind": kind, "operator": operator}
        try:
            a.update(lookup(kind, url, cid, h))
        except (SourceError, KeyError, ValueError, TypeError) as e:
            a.update({"found": None, "checked_at": now_iso(), "error": (str(e) or type(e).__name__)[:160]})
        attempts.append(a)
        if a["found"]:
            found.append(a)
            if enough(found):
                break
    hint = rec.get("block") if isinstance(rec.get("block"), int) else None
    if not enough(found) and hint is not None:  # last resort: nodes that dropped their hash index
        have = {f["operator"] for f in found}
        for kind, url, operator in [s for s in srcs if s[0] == RPC and s[2] not in have]:
            a = {"endpoint": endpoint_name(kind, url, cid), "kind": kind, "operator": operator, "block_hint_from_listing": hint}
            try:
                a.update(lookup(kind, url, cid, h, hint))
            except (SourceError, KeyError, ValueError, TypeError) as e:
                a.update({"found": None, "checked_at": now_iso(), "error": (str(e) or type(e).__name__)[:160]})
            attempts.append(a)
            if a["found"]:
                found.append(a)
                if enough(found):
                    break
    ev = {"network": rec["chain"], "chain_id": cid, "tx_found": None, "attempts": attempts}
    if not srcs:
        ev["problem"] = "no endpoint configured for this network"
        return ev
    if not found:
        answered = [a for a in attempts if a["found"] is False]
        ev["tx_found"] = False if answered and len(answered) == len(attempts) else None
        return ev
    first = found[0]
    second = next((f for f in found if f["operator"] != first["operator"]), None)
    ev.update({"tx_found": True, "answered_by": first["endpoint"], "block": first["block"],
               "block_timestamp": first["timestamp"],
               "block_time_utc": datetime.datetime.fromtimestamp(first["timestamp"], datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
               "from": first["from"], "to": first["to"]})
    if first.get("located"):
        ev["located"] = first["located"]
    statuses = [f["status"] for f in found]
    known = sorted({s for s in statuses if not s.startswith("unknown")})
    ev["execution_status"] = known[0] if len(known) == 1 else ("sources disagree: " + " / ".join(known) if known else statuses[0])
    for k in ("inputs", "outputs", "total_output_sats", "fee_sats", "to_contract_name"):
        v = next((f[k] for f in found if f.get(k) is not None), None)
        if v is not None:
            ev[k] = v
    listed = datetime.date.fromisoformat(rec["date"])
    actual = datetime.datetime.fromtimestamp(first["timestamp"], datetime.timezone.utc).date()
    delta = (actual - listed).days
    ev.update({"listed_date": rec["date"], "block_date_utc": actual.isoformat(), "date_delta_days": delta,
               "date_check": "exact" if delta == 0 else f"within tolerance ({delta:+d} day)" if abs(delta) <= DATE_TOLERANCE_DAYS else f"mismatch ({delta:+d} days)"})
    if second:
        diffs = [k for k in AGREE_FIELDS if first.get(k) is not None and second.get(k) is not None and first[k] != second[k]]
        ev["second_source"] = {"endpoint": second["endpoint"], "operator": second["operator"], "agrees": not diffs,
                               "compared": [k for k in AGREE_FIELDS if first.get(k) is not None and second.get(k) is not None]}
        if diffs:
            ev["second_source"]["differs_on"] = diffs
    else:
        ev["second_source"] = None
    return ev


# ---------------------------------------------------------------- archive

def run_node(node, args):
    p = subprocess.run([node, *args], cwd=ROOT, capture_output=True, text=True, timeout=600)
    if p.returncode:
        raise SystemExit("archive build failed: " + p.stderr.strip()[-400:])
    return p.stdout.strip()


def archive_check(records, dir_a, dir_b, node):
    """Returns (summary, per-record list). Uses prebuilt folders, or builds them with node."""
    tmp = None
    if not dir_a:
        if not node:
            return {"checked": False, "reason": "no node binary and no --archive-dir given"}, [None] * len(records)
        tmp = tempfile.mkdtemp(prefix="pm-archive-")
        dir_a, dir_b = os.path.join(tmp, "a"), os.path.join(tmp, "b")
        for d in (dir_a, dir_b):
            run_node(node, ["creative/build-archive.cjs", d])
    try:
        raw_a = open(os.path.join(dir_a, "archive-data.json"), "rb").read()
        summary = {"checked": True, "builder": "creative/build-archive.cjs", "archive_data_sha256": hashlib.sha256(raw_a).hexdigest(),
                   "archive_review_sha256": hashlib.sha256(open(os.path.join(dir_a, "archive-review.json"), "rb").read()).hexdigest(),
                   "built_by_this_run": bool(tmp), "checked_at": now_iso()}
        if dir_b:
            same = all(open(os.path.join(dir_a, f), "rb").read() == open(os.path.join(dir_b, f), "rb").read()
                       for f in ("archive-data.json", "archive-review.json", "archive-renderer.js"))
            summary["second_build_identical"] = same
        else:
            summary["second_build_identical"] = None
        try:
            blob = subprocess.run(["git", "-c", "safe.directory=*", "hash-object", "art/contact-sheet.html"], cwd=ROOT,
                                  capture_output=True, text=True).stdout.strip()
        except OSError:
            blob = ""
        summary["contact_sheet_blob"] = blob or None
        summary["contact_sheet_blob_matches_handoff"] = (blob == CONTACT_SHEET_BLOB) if blob else None
        data = json.loads(raw_a)
        recs = data["records"]
        summary["record_count"] = len(recs)
        summary["distinct_plate_digests"] = len({p["svg_sha256"] for r in recs for p in r["plates"]})
        summary["distinct_art_body_digests"] = len({p["art_body_sha256"] for r in recs for p in r["plates"]})
        out = []
        # The archive edition describes the frozen original list (incidents/verified-v1.json). A row whose
        # reference was replaced after the freeze is not part of that edition; a row whose label was only
        # tidied is compared with the label the edition was built from.
        v1_path = os.path.join(ROOT, "incidents", "verified-v1.json")
        v1 = json.load(open(v1_path))["selected"] if os.path.exists(v1_path) else None
        for i, rec in enumerate(records):
            if i >= len(recs):
                out.append({"present": False})
                continue
            a = recs[i]
            fp = rec["txHash"].lower()[2:]
            if v1 is not None and v1[i]["txHash"].lower() != rec["txHash"].lower():
                out.append({"present": True, "not_in_edition": True,
                            "note": "row added after the archive edition was frozen (replaces " + v1[i]["label"] + "); the edition keeps the original row"})
                continue
            edition_label = v1[i]["label"] if v1 is not None else rec["label"]
            orig = base64.b64decode(a["original_base64"])
            text = orig.decode("utf-8", "replace")
            out.append({"present": True, "edition_id": a["id"], "row_matches": a["row"] == i + 1,
                        "label_matches": a["label"] == edition_label,
                        "fingerprint_matches_list": a["fingerprint"] == fp,
                        "original_sha256": a["original_sha256"],
                        "original_sha256_recomputed_matches": hashlib.sha256(orig).hexdigest() == a["original_sha256"],
                        "original_shows_short_reference": (fp[:8] + "..." + fp[-8:]) in text,
                        "plates": [{"reading": p["reading"], "work_id": p["work_id"], "svg_sha256": p["svg_sha256"],
                                    "art_body_sha256": p["art_body_sha256"]} for p in a["plates"]]})
        return summary, out
    finally:
        if tmp:
            shutil.rmtree(tmp, ignore_errors=True)


# ---------------------------------------------------------------- registry

def registry_read(i):
    """registry.get(i) by raw eth_call; decodes the Incident struct by hand."""
    data = "0x9507d39a" + format(i, "064x")
    res, at = rpc_call(REGISTRY["rpc"], "eth_call", [{"to": REGISTRY["address"], "data": data}, "latest"])
    b = bytes.fromhex(res[2:])
    s = int.from_bytes(b[0:32], "big")  # offset of the struct
    w = lambda n: b[s + 32 * n: s + 32 * n + 32]
    str_off = s + int.from_bytes(w(5), "big")
    n = int.from_bytes(b[str_off:str_off + 32], "big")
    return {"txHash": "0x" + w(0).hex(), "year": int.from_bytes(w(1), "big"), "chainId": int.from_bytes(w(4), "big"),
            "label": b[str_off + 32:str_off + 32 + n].decode("utf-8", "replace"), "checked_at": at}


def registry_check(i, rec):
    try:
        cid, _ = rpc_call(REGISTRY["rpc"], "eth_chainId", [])
        if int(cid, 16) != REGISTRY["chainId"]:
            raise SourceError("registry endpoint is not " + REGISTRY["network"])
        r = registry_read(i)
    except (SourceError, ValueError, IndexError) as e:
        return {"checked": False, "reason": (str(e) or type(e).__name__)[:120], "checked_at": now_iso()}
    return {"checked": True, "checked_at": r["checked_at"], "txHash_matches_list": r["txHash"] == rec["txHash"].lower(),
            "chainId_matches_list": r["chainId"] == rec["chainId"], "year_matches_list": r["year"] == int(rec["date"][:4]),
            "stored_txHash": r["txHash"], "stored_label": r["label"]}


# ---------------------------------------------------------------- relationship

def source_urls(rec):
    urls = []
    for u in (rec.get("pm"), rec.get("rektUrl")):
        if isinstance(u, str) and u.startswith("https://") and u not in urls:
            urls.append(u)
    return urls


def fetchable(u):
    m = re.match(r"https://github\.com/([^/]+/[^/]+)/blob/(.+)$", u)
    if m:
        return f"https://raw.githubusercontent.com/{m.group(1)}/{m.group(2)}"
    m = re.match(r"https://github\.com/([^/]+/[^/]+)/?$", u)
    if m:
        return f"https://raw.githubusercontent.com/{m.group(1)}/HEAD/README.md"
    m = re.match(r"https://gist\.github\.com/([^/]+/[0-9a-f]+)/?$", u)
    if m:
        return f"https://gist.githubusercontent.com/{m.group(1)}/raw"
    return u


def source_check(rec):
    """Fetch the cited source page(s) and search for the full reference. Mechanical: it shows that
    the publication names this transaction, not what role the transaction played."""
    needle = rec["txHash"].lower()[2:]
    checks = []
    for u in source_urls(rec):
        c = {"cited_url": u, "fetched_url": fetchable(u)}
        try:
            status, body, at = http(c["fetched_url"], binary=True, timeout=60)
            text = body.decode("utf-8", "replace").lower()
            c.update({"fetched": True, "http_status": status, "fetched_at": at, "bytes": len(body),
                      "body_sha256": hashlib.sha256(body).hexdigest(), "full_reference_occurrences": text.count(needle),
                      "leading_10_hex_occurrences": text.count(needle[:10])})
        except SourceError as e:
            c.update({"fetched": False, "fetched_at": now_iso(), "error": str(e)[:120]})
        checks.append(c)
    return checks


def relationship(idx, rec, checks, findings):
    f = findings.get(str(idx))
    if f:
        if f.get("txHash", "").lower() != rec["txHash"].lower():
            raise SystemExit(f"reviewer_findings.json: entry {idx} does not carry the record's txHash")
        if f.get("relationship") not in RELATIONSHIPS:
            raise SystemExit(f"reviewer_findings.json: entry {idx} has an unknown relationship value")
        out = {"value": f["relationship"], "basis": "reviewer finding", "source_url": f.get("source_url"),
               "finding": f.get("finding"), "reviewed_at": f.get("reviewed_at"), "reviewer": f.get("reviewer"),
               "role_claim_checked": bool(f.get("role_claim_checked")), "source_checks": checks}
        return out
    hit = next((c for c in checks if c.get("fetched") and c.get("full_reference_occurrences")), None)
    if hit:
        return {"value": "corroborated", "basis": "automatic: the cited source page was fetched and contains the full reference",
                "source_url": hit["cited_url"],
                "finding": f"Fetched page contains the full 64-character reference {hit['full_reference_occurrences']} time(s). "
                           "This shows the publication names this transaction for this event; the role stated in the listing notes was not checked.",
                "reviewed_at": hit["fetched_at"], "reviewer": "tools/independent_check.py", "role_claim_checked": False,
                "source_checks": checks}
    if any(c.get("fetched") for c in checks):
        failed = [c["cited_url"] for c in checks if not c.get("fetched")]
        return {"value": "unconfirmed", "basis": "automatic: " + "; ".join(
                    (c["cited_url"] + (" fetched, full reference not in it" if c.get("fetched") else " could not be fetched (" + c.get("error", "?") + ")")) for c in checks),
                "source_url": None, "finding": "The page text as served to a plain HTTP client does not contain the full reference "
                "(it may be abbreviated, shown in an image, loaded by script, or absent). A person needs to read the source.",
                "reviewed_at": None, "reviewer": None, "role_claim_checked": False, "source_checks": checks}
    why = "no source link in the listing" if not checks else "cited source could not be fetched (" + "; ".join(c.get("error", "?") for c in checks) + ")"
    return {"value": "not reviewed", "basis": why, "source_url": None, "finding": None, "reviewed_at": None,
            "reviewer": None, "role_claim_checked": False, "source_checks": checks}


# ---------------------------------------------------------------- disposition

def dispose(ev, arch, reg):
    """One of the three dispositions and a short reason. Mechanical layers only."""
    fix, hold, notes = [], [], []
    att = ev.get("attempts", [])
    errors = [a for a in att if a["found"] is None]
    if ev.get("problem"):
        hold.append(ev["problem"])
    elif ev["tx_found"] is None:
        hold.append(f"reference could not be looked up: {len(errors)} of {len(att)} endpoints gave no usable answer"
                    + (", the rest did not return it (public nodes prune old history)" if len(errors) < len(att) else ""))
    elif ev["tx_found"] is False:
        if any(a["kind"] != RPC for a in att):
            fix.append("reference not found on the stated network by any source, including a block explorer")
        else:
            hold.append("reference not returned by any RPC node; no explorer source for this network, and nodes may prune history")
    else:
        st = ev["execution_status"]
        if st == "failed":
            fix.append("transaction executed with status failed")
        elif st.startswith("sources disagree"):
            hold.append("execution status: " + st)
        elif st.startswith("unknown"):
            hold.append("execution status could not be established: " + st)
        if abs(ev["date_delta_days"]) > DATE_TOLERANCE_DAYS:
            fix.append(f"block date {ev['block_date_utc']} (UTC) differs from listed date {ev['listed_date']} by {ev['date_delta_days']:+d} days")
        elif ev["date_delta_days"]:
            notes.append(f"block date {ev['block_date_utc']} (UTC) is {ev['date_delta_days']:+d} day from the listed date, inside the tolerance")
        s2 = ev.get("second_source")
        if not s2:
            hold.append("only one source returned the transaction; no second independent source answered")
        elif not s2["agrees"]:
            hold.append("the two sources differ on: " + ", ".join(s2["differs_on"]))
    if arch is None:
        hold.append("archive build not checked in this run")
    elif not arch.get("present"):
        fix.append("record missing from the archive build")
    elif arch.get("not_in_edition"):
        notes.append(arch["note"])
    else:
        bad = [k for k in ("row_matches", "label_matches", "fingerprint_matches_list", "original_sha256_recomputed_matches",
                           "original_shows_short_reference") if not arch[k]]
        if bad or len(arch["plates"]) != 8:
            fix.append("archive build check failed: " + ", ".join(bad or ["plate count is not 8"]))
    if reg and reg.get("checked"):
        bad = [k for k in ("txHash_matches_list", "chainId_matches_list", "year_matches_list") if not reg[k]]
        if bad:
            fix.append("test-network registry record differs from the list: " + ", ".join(bad))
    if fix:
        return "correction required", "; ".join(fix + hold)
    if hold:
        return "unresolved", "; ".join(hold)
    return "approved", "; ".join(["found on the stated network, executed, date matches, two independent sources agree, " + ("archive carries the same reference" if not (arch or {}).get("not_in_edition") else "not part of the frozen archive edition")] + notes)


COVERS = ("Mechanical layers only: (1) the reference exists on the stated network, executed, in a block whose UTC date is "
          f"within {DATE_TOLERANCE_DAYS} day of the listed date, with two sources run by different operators agreeing; "
          "(2) the rebuilt archive edition carries the same reference and its digests are recorded. "
          "It does NOT cover the event narrative, the role of the transaction, loss figures, classification, artwork or rights. "
          "See the separate `relationship` field for what was checked about the link between reference and event.")


def material(e):
    """The values whose change between runs must be kept in history. Which endpoint happened to
    answer is not one of them: public nodes come and go, the facts they return should not."""
    ev, a, r = e["evidence"], e.get("archive") or {}, e.get("registry") or {}
    return {"tx_found": ev.get("tx_found"), "execution_status": ev.get("execution_status"), "block": ev.get("block"),
            "block_timestamp": ev.get("block_timestamp"), "from": ev.get("from"), "to": ev.get("to"),
            "date_check": ev.get("date_check"),
            "second_source_agrees": (ev.get("second_source") or {}).get("agrees"),
            "fingerprint_matches_list": a.get("fingerprint_matches_list"), "original_sha256": a.get("original_sha256"),
            "plate_digests_sha256": hashlib.sha256("".join(p["svg_sha256"] + p["art_body_sha256"] for p in a.get("plates", [])).encode()).hexdigest() if a.get("plates") else None,
            "registry_txHash_matches": r.get("txHash_matches_list"), "relationship": e["relationship"]["value"],
            "relationship_source": e["relationship"].get("source_url"),
            "disposition": e["disposition"], "reason": e["reason"]}


def build_entry(i, rec, arch, findings, args):
    ev = chain_check(i, rec)
    reg = None if args.skip_registry else registry_check(i, rec)
    checks = [] if args.skip_sources else source_check(rec)
    e = {"id": i, "row": i + 1, "label": rec["label"], "network": rec["chain"], "chain_id": rec["chainId"],
         "listed_date": rec["date"], "reference": rec["txHash"].lower(), "evidence": ev, "archive": arch, "registry": reg,
         "relationship": relationship(i, rec, checks, findings) if not args.skip_sources or str(i) in findings else
         {"value": "not reviewed", "basis": "source check skipped in this run", "source_checks": []}}
    e["disposition"], e["reason"] = dispose(ev, arch, reg)
    e["disposition_covers"] = "mechanical layers only (see top of ledger)"
    e["listing_comparison"] = {  # the listing's own block / sender / to, compared only after our own fetch
        k: {"listed": lv, "independent": iv, "agrees": lv == iv}
        for k, lv, iv in (("block", rec.get("block"), ev.get("block")), ("sender", low(rec.get("sender")), ev.get("from")),
                          ("to", low(rec.get("to")), ev.get("to"))) if ev.get("tx_found")}
    return e


def git_head():
    try:
        return subprocess.run(["git", "-c", "safe.directory=*", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True, text=True).stdout.strip() or None
    except OSError:
        return None


def counts(entries):
    d = {k: 0 for k in DISPOSITIONS}
    r = {k: 0 for k in RELATIONSHIPS}
    for e in entries:
        d[e["disposition"]] += 1
        r[e["relationship"]["value"]] += 1
    return {"disposition": d, "relationship": r}


def diff_entries(old, new):
    mo, mn = material(old), material(new)
    return {k: {"was": mo[k], "now": mn[k]} for k in mn if mo[k] != mn[k]}


def render_md(L):
    recs, c = L["records"], counts(L["records"])
    last = L["runs"][-1]
    o = ["# POSTMORTEM independent review ledger", "",
         "Generated by `tools/independent_check.py` from `creative/review/ledger.json`. Do not edit by hand; edit",
         "`reviewer_findings.json` (reviewer findings) or re-run the tool.", "",
         f"- Records: {len(recs)}. Last run: {last['finished_at']} ({last['mode']}), tool version {last['tool_version']}, repository commit `{(last.get('git_head') or 'unknown')[:12]}`.",
         f"- Runs recorded: {len(L['runs'])}. Records whose values changed in a later run keep the earlier values in their `history`.", "",
         "## What a disposition means here", "", L["disposition_covers"], "",
         f"Date tolerance: the block's UTC date may differ from the listed date by at most {DATE_TOLERANCE_DAYS} day; any non-zero difference is listed below.", "",
         "## Counts", "", "| Disposition | Records |", "|---|---|"]
    o += [f"| {k} | {v} |" for k, v in c["disposition"].items()]
    o += ["", "| Relationship of reference to event | Records |", "|---|---|"]
    o += [f"| {k} | {v} |" for k, v in c["relationship"].items()]
    o += ["", "Relationship values: `corroborated` = a source that was actually fetched names this exact reference for this event "
          "(automatic entries only prove the page contains the reference; see `role_claim_checked`); "
          "`plausible from on-chain data` = on-chain facts fit the listing but no fetched source names the reference; "
          "`unconfirmed` = the cited page was fetched and the full reference is not in it; `not reviewed` = nothing was checked.", ""]
    cor = [e for e in recs if e["relationship"]["value"] == "corroborated"]
    by_rev = [e for e in cor if e["relationship"].get("basis") == "reviewer finding"]
    o += [f"Of the {len(cor)} `corroborated` records, {len(by_rev)} rest on a reviewer reading the fetched source text "
          f"({sum(1 for e in by_rev if e['relationship'].get('role_claim_checked'))} of those also confirm the role stated in the listing notes) and "
          f"{len(cor) - len(by_rev)} are automatic: the cited page was fetched and contains the full reference, nothing more. "
          "An automatic match on a page that lists many events does not by itself tie the reference to this event.", ""]
    hint = [e for e in recs if any(a.get("located") for a in e["evidence"].get("attempts", []))]
    o += [f"## Located through the listed block ({len(hint)})", "",
          "For these, a node no longer answered a lookup by hash, so the tool read the block number given in the listing and "
          "checked that the node's own copy of that block contains the reference. The block number is used as a search hint only.", ""]
    o += [f"- {e['id']} {e['label']} ({e['network']}): " + ", ".join(a["endpoint"] for a in e["evidence"]["attempts"] if a.get("located")) for e in hint] or ["None."]
    o += [""]
    a = L.get("archive_build") or {}
    o += ["## Archive rebuild", ""]
    if a.get("checked"):
        o += [f"- `archive-data.json` SHA-256: `{a['archive_data_sha256']}`", f"- `archive-review.json` SHA-256: `{a['archive_review_sha256']}`",
              f"- Second build byte-identical: {a['second_build_identical']}",
              f"- Records: {a['record_count']}; distinct plate digests: {a['distinct_plate_digests']}; distinct art-body digests: {a['distinct_art_body_digests']}",
              f"- Original contact sheet blob `{a.get('contact_sheet_blob')}` matches the handoff: {a.get('contact_sheet_blob_matches_handoff')}",
              "- Plate digests are those produced by the project's own builder; this tool recomputes the 256 original artwork digests itself but has no second renderer for the 2,048 plates."]
    else:
        o += ["- Not checked: " + str(a.get("reason"))]
    rg = [e["registry"] for e in recs if e.get("registry")]
    o += ["", "## Test-network registry", ""]
    if rg:
        ok = sum(1 for r in rg if r.get("checked") and r["txHash_matches_list"] and r["chainId_matches_list"] and r["year_matches_list"])
        o += [f"- {REGISTRY['network']} registry `{REGISTRY['address']}`: {ok} of {len(recs)} stored records read back and equal to the list (reference, network id, year); "
              f"{sum(1 for r in rg if not r.get('checked'))} could not be read."]
    else:
        o += ["- Not checked in the last run."]
    bad = [e for e in recs if e["disposition"] != "approved"]
    o += ["", f"## Records not approved ({len(bad)})", ""]
    if bad:
        o += ["| Id | Row | Label | Network | Listed date | Disposition | Reason |", "|---|---|---|---|---|---|---|"]
        o += [f"| {e['id']} | {e['row']} | {e['label']} | {e['network']} | {e['listed_date']} | {e['disposition']} | {e['reason']} |" for e in bad]
    else:
        o += ["None."]
    near = [e for e in recs if e["evidence"].get("date_delta_days")]
    o += ["", f"## Date differences ({len(near)})", ""]
    if near:
        o += ["| Id | Label | Listed date | Block time (UTC) | Difference |", "|---|---|---|---|---|"]
        o += [f"| {e['id']} | {e['label']} | {e['listed_date']} | {e['evidence']['block_time_utc']} | {e['evidence']['date_delta_days']:+d} day(s) |" for e in near]
    else:
        o += ["None: every block date equals the listed date."]
    lc = [(e, k, v) for e in recs for k, v in (e.get("listing_comparison") or {}).items() if not v["agrees"] and not (e["chain_id"] == 0 and k != "block")]
    o += ["", f"## Differences from the listing's own block / sender / recipient ({len(lc)})", ""]
    if lc:
        o += ["| Id | Label | Field | Listing | Independent |", "|---|---|---|---|---|"]
        o += [f"| {e['id']} | {e['label']} | {k} | `{v['listed']}` | `{v['independent']}` |" for e, k, v in lc]
    else:
        o += ["None."]
    weak = [e for e in recs if e["relationship"]["value"] in ("unconfirmed", "plausible from on-chain data") or
            (e["relationship"]["value"] == "not reviewed" and e["id"] < 34)]
    rev = [e for e in recs if e["relationship"].get("basis") == "reviewer finding"]
    o += ["", f"## Reviewer findings on the relationship ({len(rev)})", ""]
    if rev:
        o += ["| Id | Label | Relationship | Finding | Source |", "|---|---|---|---|---|"]
        o += [f"| {e['id']} | {e['label']} | {e['relationship']['value']} | {e['relationship'].get('finding') or ''} | {e['relationship'].get('source_url') or ''} |" for e in rev]
    else:
        o += ["None recorded."]
    o += ["", f"## Relationship not established ({len(weak)} listed: every `unconfirmed` or `plausible` record, and any early record left `not reviewed`)", ""]
    if weak:
        o += ["| Id | Label | Relationship | Basis |", "|---|---|---|---|"]
        o += [f"| {e['id']} | {e['label']} | {e['relationship']['value']} | {e['relationship'].get('basis') or ''} |" for e in weak]
    ch = [(r["run_id"], x) for r in L["runs"] for x in r.get("changes", [])]
    o += ["", f"## Changes between runs ({len(ch)})", ""]
    if ch:
        o += ["| Run | Id | Field | Was | Now |", "|---|---|---|---|---|"]
        o += [f"| {rid} | {x['id']} | {k} | `{v['was']}` | `{v['now']}` |" for rid, x in ch for k, v in x["changes"].items()]
    else:
        o += ["None."]
    o += ["", "## Not covered by this ledger", "",
          "- Whether each listed event happened as described, its loss figure and classification (checklist items 2 and 3 beyond reference existence).",
          "- The role of each transaction within its event, except where a reviewer finding says so.",
          "- Visual review, print legibility, rights, accessibility, artist approval and the oral history (items 4 to 6).", "",
          "## Re-run", "", "```bash", "# from the repository root; standard-library Python 3, read-only network use",
          "node creative/build-archive.cjs .review-cache/archive-a && node creative/build-archive.cjs .review-cache/archive-b",
          "python3 tools/independent_check.py --archive-dir .review-cache/archive-a --archive-dir-2 .review-cache/archive-b",
          "# or let the tool build both copies itself:   python3 tools/independent_check.py --node \"$(which node)\"",
          "python3 tools/independent_check.py --verify            # re-fetch everything live, print differences, write nothing",
          "python3 tools/independent_check.py --verify --record   # same, and append the run and any differences to the ledger",
          "python3 tools/independent_check.py --refresh ...       # ignore cached answers in a normal run", "```", "",
          "Answers are cached in `.review-cache/` (ignored by git). A normal run reuses them, so an interrupted run resumes; "
          "`checked_at` always shows when an answer was actually fetched.", ""]
    return "\n".join(o)


def write_json(path, obj):
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        json.dump(obj, f, indent=1, ensure_ascii=False)
        f.write("\n")
    os.replace(tmp, path)


def main():
    ap = argparse.ArgumentParser(description="Independent check of the archive references; maintains creative/review/ledger.json")
    ap.add_argument("--archive-dir"), ap.add_argument("--archive-dir-2"), ap.add_argument("--node", default=shutil.which("node"))
    ap.add_argument("--verify", action="store_true"), ap.add_argument("--record", action="store_true")
    ap.add_argument("--refresh", action="store_true"), ap.add_argument("--skip-registry", action="store_true")
    ap.add_argument("--skip-sources", action="store_true"), ap.add_argument("--only"), ap.add_argument("--workers", type=int, default=6)
    ap.add_argument("--render-only", action="store_true")
    args = ap.parse_args()
    if args.render_only:
        with open(LEDGER_JSON) as f:
            L = json.load(f)
        with open(LEDGER_MD, "w") as f:
            f.write(render_md(L))
        return 0
    with open(os.path.join(ROOT, "incidents", "verified.json")) as f:
        records = json.load(f)["selected"]
    findings = {}
    if os.path.exists(FINDINGS):
        with open(FINDINGS) as f:
            findings = json.load(f).get("findings", {})
    old = None
    if os.path.exists(LEDGER_JSON):
        with open(LEDGER_JSON) as f:
            old = json.load(f)
    if args.verify:
        if not old:
            raise SystemExit("--verify needs an existing ledger")
        OPTS.refresh, OPTS.write_cache = True, False
    elif args.refresh:
        OPTS.refresh = True
    started = now_iso()
    arch_summary, arch = archive_check(records, args.archive_dir, args.archive_dir_2, args.node)
    ids = [int(x) for x in args.only.split(",")] if args.only else list(range(len(records)))
    done = [0]

    def work(i):
        e = build_entry(i, records[i], arch[i], findings, args)
        done[0] += 1
        print(f"[{done[0]}/{len(ids)}] {i:3d} {e['disposition']:19s} {e['relationship']['value']:13s} {records[i]['label'][:40]}", file=sys.stderr, flush=True)
        return e

    with ThreadPoolExecutor(max_workers=args.workers) as ex:
        entries = list(ex.map(work, ids))
    run = {"run_id": started, "started_at": started, "finished_at": now_iso(), "tool_version": TOOL_VERSION, "git_head": git_head(),
           "mode": "verify (live re-fetch, evidence not replaced)" if args.verify else "check" + (" (cache ignored)" if args.refresh else ""),
           "records_checked": len(entries), "archive_data_sha256": arch_summary.get("archive_data_sha256")}
    old_by_id = {e["id"]: e for e in old["records"]} if old else {}
    changes = [{"id": e["id"], "label": e["label"], "changes": d} for e in entries
               if e["id"] in old_by_id for d in [diff_entries(old_by_id[e["id"]], e)] if d]
    if old and (old.get("archive_build") or {}).get("archive_data_sha256") != arch_summary.get("archive_data_sha256"):
        changes.append({"id": "archive", "label": "archive build", "changes": {"archive_data_sha256": {
            "was": (old.get("archive_build") or {}).get("archive_data_sha256"), "now": arch_summary.get("archive_data_sha256")}}})
    run["changes"] = changes
    for x in changes:
        for k, v in x["changes"].items():
            print(f"DIFFERENCE id {x['id']} ({x['label']}) {k}: {v['was']!r} -> {v['now']!r}")
    if args.only and not args.verify:
        print(json.dumps(entries, indent=1))
        print("--only given: ledger not written", file=sys.stderr)
        return 0
    if args.verify:
        print(f"verify: {len(entries)} records re-fetched live, {len(changes)} with differences from the ledger")
        if args.record:
            run["counts_this_run"] = counts(entries)
            old["runs"].append(run)
            write_json(LEDGER_JSON, old)
            with open(LEDGER_MD, "w") as f:
                f.write(render_md(old))
            print("run appended to the ledger; stored evidence left as it was")
        return 1 if changes else 0
    for e in entries:  # carry history forward; never drop what an earlier run recorded
        prev = old_by_id.get(e["id"])
        e["first_checked_run"] = prev["first_checked_run"] if prev else started
        e["last_checked_run"] = started
        e["history"] = list(prev.get("history", [])) if prev else []
        if prev:
            d = diff_entries(prev, e)
            if not d:  # same facts: keep the evidence as first recorded, with its original fetch times
                e["evidence"] = prev["evidence"]
            if d:
                e["history"].append({"replaced_by_run": started, "recorded_in_run": prev["last_checked_run"], "changes": d,
                                     "previous_evidence": prev["evidence"], "previous_relationship": prev["relationship"],
                                     "previous_disposition": prev["disposition"], "previous_reason": prev["reason"]})
    run["counts"] = counts(entries)
    L = {"schema": "postmortem-independent-review-ledger-v1",
         "about": "Independent check of the 256 archive references. Produced by tools/independent_check.py; see creative/INDEPENDENT_REVIEW.md.",
         "disposition_values": list(DISPOSITIONS), "disposition_covers": COVERS, "relationship_values": list(RELATIONSHIPS),
         "date_tolerance_days": DATE_TOLERANCE_DAYS, "tool_version": TOOL_VERSION,
         "independence": "No value in this ledger is copied from the listing pipeline. Only label, network, chain id, date, reference and source link are read from incidents/verified.json.",
         "registry": REGISTRY if not args.skip_registry else None, "archive_build": arch_summary,
         "runs": (old["runs"] if old else []) + [run], "records": entries}
    os.makedirs(REVIEW, exist_ok=True)
    write_json(LEDGER_JSON, L)
    with open(LEDGER_MD, "w") as f:
        f.write(render_md(L))
    c = run["counts"]
    print(json.dumps(c), f"changes from previous ledger: {len(changes)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
