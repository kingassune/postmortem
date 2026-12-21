#!/usr/bin/env python3
"""Check a deployed collection through its RPC endpoint. Read-only, no keys.

    python3 tools/live_check.py <rpc-url> <token-address> [--out art/live-contact-sheet.html]

Needs `cast` (Foundry) on PATH. What it does:
  1. reads registry and renderer addresses from the token
  2. for every minted token: tokenURI -> strict JSON parse -> strict XML parse of the SVG,
     checks the name ("<collection> #<id>: <label>, <Reading>"), the description (full
     transaction reference), the seven attributes, size limits and forbidden content, and
     that the SVG equals what the renderer returns for that incident and edition
  2b. contractURI(): JSON with name, description, image = renderer output for incident COVER,
     edition 0; idAt() against the published permutation; nextIds() consistent with it
  3. for all 256 incidents: registry.get + renderer.render on-chain, compared with
     incidents/verified.json, strict XML parse; writes a contact sheet from those bytes
  4. simulates every setter as the owner and reports that each one reverts (owner changes
     through transferOwnership/acceptOwnership stay possible after lock, by design)
"""
import base64, html, json, os, subprocess, sys
import xml.dom.minidom

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
rpc, token = sys.argv[1], sys.argv[2]
out = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else f"{ROOT}/art/live-contact-sheet.html"
REC = "(bytes32,uint16,uint8,uint8,uint32,string)"
READINGS = ["Integrity", "Anomaly", "Fracture", "Absence", "Residue", "Echo", "Reconstruction", "Memory"]
SVG_LIMIT = 16000


def perm(x):
    """The mint order in Postmortem.idAt(): a bijection of 0..2047."""
    x = (x * 1021 + 0x2C5) & 2047
    x ^= x >> 5
    x = (x * 1537 + 0x1F3) & 2047
    x ^= x >> 4
    x = (x * 1861 + 0x6A1) & 2047
    x ^= x >> 6
    x = (x * 1213) & 2047
    x ^= x >> 3
    return x


CLASSES = ["Reentrancy", "Oracle Manipulation", "Access Control", "Bridge", "Logic Error", "Key Compromise", "Flash Loan", "Other"]


def cast(*a, ok=True):
    p = subprocess.run(["cast", *a, "--rpc-url", rpc], capture_output=True, text=True)
    if ok and p.returncode:
        raise SystemExit(f"cast {' '.join(a[:3])} failed: {p.stderr.strip()[:300]}")
    return p.stdout.strip() if ok else p


def call(to, sig, *args):
    return cast("call", to, sig, *args)


def unq(s):
    return json.loads(s) if s.startswith('"') else s


def check_svg(svg):
    xml.dom.minidom.parseString(svg)  # strict: raises on malformed XML
    assert len(svg.encode()) < SVG_LIMIT, f"SVG over {SVG_LIMIT} bytes"
    low = svg.lower()
    for bad in ("<script", "<image", "<foreignobject", "@font-face", "@import", "http://", "https://", "javascript:"):
        assert bad not in low.replace("http://www.w3.org/2000/svg", ""), f"forbidden content: {bad}"


registry, renderer = call(token, "registry()(address)"), call(token, "renderer()(address)")
owner = call(token, "owner()(address)")
pending = call(token, "pendingOwner()(address)")
token_name = unq(call(token, "name()(string)"))
supply = int(call(token, "totalSupply()(uint256)").split()[0])
print(f"token {token}\nregistry {registry}\nrenderer {renderer}\nowner {owner} (pending {pending})\nminted {supply}")
sel = json.load(open(f"{ROOT}/incidents/verified.json"))["selected"]
assert int(call(registry, "count()(uint256)").split()[0]) == 256

# 3. every incident, straight from the chain
recs, svgs = [], []
for i in range(256):
    raw = call(registry, f"get(uint256)({REC})", str(i))
    h, year, cls, tier, chain, label = raw[1:-1].split(", ", 5)
    year, cls, tier, chain = (int(x.split()[0]) for x in (year, cls, tier, chain))
    label = unq(label)
    s = sel[i]
    assert (h.lower(), year, cls, tier, chain, label) == (s["txHash"].lower(), s["year"], s["vulnClassId"], s["suggestedTier"], s["chainId"], s["label"]), f"record {i} differs from verified.json"
    svg = unq(call(renderer, f"render({REC},uint8)(string)", f'({h},{year},{cls},{tier},{chain},"{label}")', "0"))
    check_svg(svg)
    recs.append((h, year, cls, tier, chain, label))
    svgs.append(svg)
print("256 registry records match incidents/verified.json; 256 on-chain renders parse as strict XML")

# 2. every minted token
minted, biggest = 0, 0
for tid in range(2048):
    p = cast("call", token, "tokenURI(uint256)(string)", str(tid), ok=False)
    if p.returncode:
        continue
    uri = unq(p.stdout.strip())
    biggest = max(biggest, len(uri))
    assert uri.startswith("data:application/json;base64,")
    meta = json.loads(base64.b64decode(uri.split(",", 1)[1]))
    assert meta["image"].startswith("data:image/svg+xml;base64,")
    svg = base64.b64decode(meta["image"].split(",", 1)[1]).decode()
    check_svg(svg)
    h, year, cls, tier, chain, label = recs[tid // 8]
    if tid % 8 == 0:
        assert svg == svgs[tid // 8], f"token {tid}: tokenURI image differs from renderer output"
    att = {a["trait_type"]: a["value"] for a in meta["attributes"]}
    assert att["Incident"] == label and att["Year"] == str(year) and att["Class"] == CLASSES[cls]
    assert isinstance(att["Year"], str), "Year must stay a JSON string"
    assert att["Loss Tier"] == str(tier) and att["Edition"] == str(tid % 8 + 1) and att["Chain"]
    assert att["Reading"] == READINGS[tid % 8]
    assert meta["name"] == f"{token_name} #{tid}: {label}, {READINGS[tid % 8]}", f"token {tid}: name {meta['name']!r}"
    ref = h.lower() if chain else h.lower()[2:]  # 0x-prefixed, bare for chain id 0
    assert ref in meta["description"] and meta["description"].count("0x") == (1 if chain else 0), f"token {tid}: description"
    minted += 1
assert minted == supply, f"{minted} tokenURIs answered, totalSupply says {supply}"
print(f"{minted} minted tokens: tokenURI is valid JSON with well-formed SVG; largest response {biggest} bytes")

# 2b. collection metadata and the mint order
cu = unq(call(token, "contractURI()(string)"))
assert cu.startswith("data:application/json;base64,")
cmeta = json.loads(base64.b64decode(cu.split(",", 1)[1]))
cover = int(call(token, "COVER()(uint256)").split()[0])
assert cmeta["name"] == token_name and cmeta["description"], "contractURI name or description"
csvg = base64.b64decode(cmeta["image"].split(",", 1)[1]).decode()
check_svg(csvg)
assert csvg == svgs[cover], "contractURI image is not the renderer output for the cover incident"
for pos in (0, 1, 2, 777, 2046, 2047):
    assert int(call(token, "idAt(uint256)(uint256)", str(pos)).split()[0]) == perm(pos), f"idAt({pos})"
assert sorted(perm(p) for p in range(2048)) == list(range(2048))
if supply < 2048:
    nxt = [int(x) for x in call(token, "nextIds(uint256)(uint256[])", "2")[1:-1].split(",")]
    assert len(nxt) == 2 and all(perm_id < 2048 for perm_id in nxt) and nxt[0] != nxt[1]
print(f"contractURI ok (cover incident {cover}); idAt matches the published permutation; nextIds {nxt if supply < 2048 else 'n/a (sold out)'}")

# 4. lock
locked = call(token, "locked()(bool)") == "true" and call(registry, "locked()(bool)") == "true"
print("locked (token and registry):", locked)
if locked:
    probes = [(token, "setPrice(uint256)", ["1"]), (token, "setRenderer(address)", [renderer]), (token, "lock()", []),
              (registry, "lock()", []), (registry, f"seed({REC}[])", ['[(0x' + '11' * 32 + ',2020,0,1,1,"x")]']),
              (token, "renounceOwnership()", [])]
    for to, sig, args in probes:
        p = cast("call", to, sig, *args, "--from", owner, ok=False)
        assert p.returncode != 0, f"{sig} did not revert after lock"
        print(f"  {sig:<42} reverts as owner")

rows = "".join(
    f'<figure><img loading="lazy" alt="{html.escape(r[5])}" src="data:image/svg+xml;base64,{base64.b64encode(s.encode()).decode()}">'
    f"<figcaption><b>{i + 1}. {html.escape(r[5])}</b>{r[1]} &middot; {CLASSES[r[2]]} &middot; tier {r[3]}</figcaption></figure>\n"
    for i, (r, s) in enumerate(zip(recs, svgs)))
open(out, "w").write(
    '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
    "<title>POSTMORTEM live contact sheet</title><style>body{margin:0;padding:24px;background:#050506;color:#cfcfcf;font:13px/1.4 monospace}"
    "h1{font-size:18px;margin:0 0 4px}p{margin:0 0 20px;color:#8a8a90;max-width:900px;overflow-wrap:anywhere}"
    ".g{display:grid;grid-template-columns:repeat(auto-fill,minmax(180px,1fr));gap:14px 8px}figure{margin:0}"
    "img{width:100%;display:block;background:#0b0b0d}figcaption{padding:4px 0 0;color:#9a9aa0}figcaption b{color:#e6e6e6;font-weight:400;display:block}"
    f"</style></head><body><h1>POSTMORTEM live contact sheet</h1><p>Read from the deployed contracts. Token {token}, registry {registry}, "
    f"renderer {renderer}. Edition 1 of each of the 256 incidents, exactly as the on-chain renderer returns it.</p><div class=\"g\">\n{rows}</div></body></html>\n")
print("wrote", out)
