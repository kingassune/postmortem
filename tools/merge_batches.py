#!/usr/bin/env python3
"""Merge research batch files into incidents/researched.json.

    python3 tools/merge_batches.py <dir with batch_*.json>

Only records marked VERIFIED by the researcher are taken, and every one is
re-checked by tools/build_incidents.py afterwards. Dropped entries are kept in
incidents/research_dropped.json so the reasons stay on record.
"""
import glob, json, os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLASSES = ["reentrancy", "oracle manipulation", "access control", "bridge", "logic error", "key compromise", "flash loan", "other"]
recs = json.load(open(f"{ROOT}/incidents/researched.json"))
rekt = json.load(open(f"{ROOT}/incidents/rekt_leaderboard.json"))
for r in recs:  # fold the old side table into the records
    if "rektRank" not in r:
        k = rekt.get(r["label"])
        r["rektRank"], r["rektAmountM"], r["slug"] = (k[0], k[1], k[2]) if k else (0, 0, "")
have_hash = {r["txHash"].lower() for r in recs}
have_label = {r["label"].lower() for r in recs}
have_slug = {r["slug"] for r in recs if r["slug"]}
dropped_path = f"{ROOT}/incidents/research_dropped.json"
dropped = json.load(open(dropped_path)) if os.path.exists(dropped_path) else []
seen_drop = {(d.get("slug"), d.get("label")) for d in dropped}
added = skipped = 0
for path in sorted(glob.glob(os.path.join(sys.argv[1], "batch_*.json"))):
    for b in json.load(open(path)):
        if b.get("status") != "VERIFIED":
            key = (b.get("slug"), b.get("label"))
            if key not in seen_drop:
                seen_drop.add(key)
                dropped.append({k: b.get(k) for k in ("label", "slug", "rektRank", "rektAmountM", "reason_if_dropped")})
            continue
        h = b["txHash"].lower()
        label = re.sub(r"\s+", " ", b["label"]).strip()
        ok = (re.fullmatch(r"0x[0-9a-f]{64}", h) and 1 <= len(label) <= 64 and re.fullmatch(r"[ -~]+", label)
              and not re.search(r'["\\<>&]', label) and b["vulnClass"] in CLASSES
              and re.fullmatch(r"\d{4}-\d\d-\d\d", b["date"]) and isinstance(b["chainId"], int))
        if not ok or h in have_hash or (b.get("slug") and b["slug"] in have_slug):
            skipped += 1
            print("skip", path[-12:], label, "(invalid)" if not ok else "(duplicate)")
            continue
        if label.lower() in have_label:
            label = f"{label} ({b['date'][:7]})"
        have_hash.add(h); have_label.add(label.lower()); have_slug.add(b.get("slug") or "")
        rec = {"label": label, "chain": b["chain"], "chainId": b["chainId"], "date": b["date"], "txHash": h,
               "vulnClass": b["vulnClass"], "loss": b.get("loss", ""), "pm": b["pm"], "notes": b.get("notes", ""),
               "rektRank": b.get("rektRank") or 0, "rektAmountM": b.get("rektAmountM") or 0, "slug": b.get("slug", "")}
        if b.get("rpc"):
            rec["rpc"] = b["rpc"]
        recs.append(rec)
        added += 1
json.dump(recs, open(f"{ROOT}/incidents/researched.json", "w"), indent=1)
json.dump(dropped, open(dropped_path, "w"), indent=1)
print(f"added {added}, skipped {skipped}, total researched {len(recs)}, dropped on record {len(dropped)}")
