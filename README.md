# POSTMORTEM (working title)

Fixed-supply ERC-721 collection on Base: 256 incidents x 8 editions, 2,048 tokens. Every image is generated and stored
fully on-chain, drawn from the public transaction hash of a historic smart
contract exploit. It is a visual record of incidents. Nothing in this repo
reproduces attack code.

Spec: [`WORK_ORDER.md`](WORK_ORDER.md). Art is CC0, code is MIT.

## Status

| Milestone | State |
|---|---|
| 1. Renderer prototype + contact sheet | done; new artwork "Raw + glitch" approved by owner 2026-12-20 and ported to `src/Renderer.sol` |
| 2. Incident list (`INCIDENTS.md`) | 256 selected of 278 verified; the first 32 were signed off, the expansion to 256 awaits sign-off |
| 3. Contracts and tests | done for 256 x 8, 44 tests pass (all 2,048 tokens match the art reference byte for byte), see `docs/TEST_REPORT.md`; awaiting owner review |
| 4. Base Sepolia deploy | done 2026-12-20: deployed, source verified, live check passed (256 records match, 256 on-chain renders parse, setters revert after lock); addresses in `deployments/base-sepolia.md`, sheet in `art/live-contact-sheet.html`. That deployment carries the first artwork and is locked; the new artwork needs a fresh deploy |
| 5. Mint page | done (`mint/`), tested in a headless browser against a local chain; not yet tried with a real wallet |
| 6. Mainnet package | done: `script/Deploy.s.sol` and `docs/RUNBOOK.md`. The owner runs it |

## Start here

- `docs/HOW_IT_WORKS.md`: how the incident list becomes the artwork, step by step.
- `docs/REVIEW_BRIEF.md`: state of the project and where it is weakest, for reviewers.
- `INCIDENTS.md`: the 256 incidents with their transactions and notes.
- `docs/RUNBOOK.md`: how the owner deploys, on testnet and mainnet.

## Contact sheet

```bash
forge script script/ContactSheet.s.sol   # no chain, no keys; EDITION=0..7 picks the edition shown
open art/contact-sheet.html
```

The sheet calls the real `src/Renderer.sol` with the real dataset, so each image is
byte-for-byte what `tokenURI` will embed for that incident.

## Changes to the work order

Decided by the owner on 2026-12-18, after the work order was written:

- 256 incidents x 8 editions (2,048 tokens) instead of 32 x 8.
- Incidents come off the rekt.news leaderboard plus historical hacks, including exchange drains and Bitcoin-era incidents.
- Bitcoin transactions are allowed; they use chain id 0.

Decided by the owner on 2026-12-20:

- New artwork, "Raw + glitch", replaces the glyph grid of the work order.
- The art no longer encodes `vulnClass` (it was the palette) or `lossTier` (it was the
  density). Both stay as metadata attributes only. The palette now comes from the hash.
- The viewBox is 1000 x 1090 (a 1000 x 1000 picture over a 90-high footer), not 1000 x 1000.
- Metadata has one more attribute, Reading, with the name of the edition's reading.

Still open: the reserve (up to 208 ids, about 10%), the per-wallet cap (2 in the work order), name and price.

## Rebuilding the dataset

```bash
python3 tools/build_incidents.py      # re-verify every transaction, write INCIDENTS.md + incidents/verified.json
python3 tools/gen_incident_data.py    # write src/IncidentData.sol from the selection
forge fmt
```

## How a piece is drawn

The artwork is "Raw + glitch": a field of coloured slabs split by a fracture, with hand
marks and a colour-split glitch. Full rules and a worked example: `docs/HOW_IT_WORKS.md`.

- Specification: `art/reference/rawglitch.js` (whole numbers only). `src/Renderer.sol` is a
  port of it and the tests check that all 2,048 tokens come out byte-for-byte the same.
- Everything is drawn from the transaction hash, plus the year (written in the picture) and
  the chain id (whether the footer id has `0x`).
- The fracture and the rotation come from the first three bytes of the hash, so the 8
  editions of an incident share them. The edition picks one of eight readings of the same
  plan: Integrity, Anomaly, Fracture, Absence, Residue, Echo, Reconstruction, Memory.
- Footer: the reading, the edition number and the full transaction id.
- The first artwork (glyph grid) is kept in `src/legacy/RendererV1.sol`; nothing deploys it.
