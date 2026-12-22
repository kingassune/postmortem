# POSTMORTEM (working title)

Fixed-supply ERC-721 collection on Base: 256 incidents x 8 editions, 2,048 tokens. Every image is generated and stored
fully on-chain, drawn from the public transaction hash of a historic smart
contract exploit. It is a visual record of incidents. Nothing in this repo
reproduces attack code.

Spec: [`WORK_ORDER.md`](WORK_ORDER.md). Art is CC0, code is MIT.

## Status

| Milestone | State |
|---|---|
| 1. Renderer prototype + contact sheet | done; "Raw + glitch II" (2026-12-21), where the record shapes the plate, is in `src/Renderer.sol` |
| 2. Incident list (`INCIDENTS.md`) | 256 selected; labels, amounts and three rows corrected on the owner's instructions 2026-12-21; final sign-off open |
| 3. Contracts and tests | done for 256 x 8, 60 tests pass (all 2,048 tokens match the art reference byte for byte), see `docs/TEST_REPORT.md`; not externally audited |
| 4. Base Sepolia deploy | done 2026-12-21 with the current art and list; addresses in `deployments/base-sepolia.md`, sheet drawn from the chain in `art/live-contact-sheet.html` |
| 5. Mint page | done (`mint/`, and the full site in `site/`), tested in a headless browser; not yet tried with a real wallet |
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
- Metadata has one more attribute, Reading, with the name of the edition's reading.

Decided by the owner on 2026-12-21:

- Raw + glitch II: loss tier sets the size of the block, vulnerability class the form of the break, year the
  palette, and the hash the rest. The viewBox is 1000 x 1000 again.
- An incident stays if it was a hack or money was stolen. Loss follows the money actually taken. Labels are uniform.
- Tokens mint in a fixed scattered order, not 0, 1, 2.
- Official prints are for token holders only: `docs/PRINT_PROGRAM.md`.

Still open: the reserve (up to 208 ids, about 10%), the per-wallet cap (2 in the work order), name and price.

## Rebuilding the dataset

```bash
python3 tools/gen_incident_data.py    # write src/IncidentData.sol from incidents/verified.json
forge fmt
```

`incidents/verified.json` is the authoritative list and carries hand-reviewed corrections. `tools/build_incidents.py`
built the original list (`incidents/verified-v1.json`) from research; run again it would undo the corrections, so it now
refuses unless given `--overwrite-corrections`.

## How a piece is drawn

The artwork is "Raw + glitch II": a cut block, broken in the way the incident broke, with hand
marks and a colour-split glitch. Full rules and a worked example: `docs/HOW_IT_WORKS.md`.

- Specification: `art/reference/rawglitch2.js` (whole numbers only). `src/Renderer.sol` is a
  port of it and the tests check that all 2,048 tokens come out byte-for-byte the same.
- Drawn from the stored record: loss tier (block size), class (form of the break), year (palette and the struck
  date), label and chain id (footer), and the transaction hash (composition, surfaces, footer bars).
- The 8 editions of an incident share one structure. The edition picks one of eight readings of it: Integrity, Anomaly, Fracture, Absence, Residue, Echo, Reconstruction, Memory.
- Footer: the label, the full transaction id, the edition boxes and the reading.
- Earlier artworks are kept in `src/legacy/`; nothing deploys them.
