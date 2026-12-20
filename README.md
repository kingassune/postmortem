# POSTMORTEM (working title)

Fixed-supply ERC-721 collection on Base: 256 incidents x 8 editions, 2,048 tokens. Every image is generated and stored
fully on-chain, drawn from the public transaction hash of a historic smart
contract exploit. It is a visual record of incidents. Nothing in this repo
reproduces attack code.

Spec: [`WORK_ORDER.md`](WORK_ORDER.md). Art is CC0, code is MIT.

## Status

| Milestone | State |
|---|---|
| 1. Renderer prototype + contact sheet | done, look approved by owner 2026-12-18 |
| 2. Incident list (`INCIDENTS.md`) | 256 selected of 278 verified; the first 32 were signed off, the expansion to 256 awaits sign-off |
| 3. Contracts and tests | done for 256 x 8, 41 tests pass, see `docs/TEST_REPORT.md`; awaiting owner review |
| 4. Base Sepolia deploy | done 2026-12-20: deployed, source verified, live check passed (256 records match, 256 on-chain renders parse, setters revert after lock); addresses in `deployments/base-sepolia.md`, sheet in `art/live-contact-sheet.html`; awaiting owner review |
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

Still open: the reserve (up to 208 ids, about 10%), the per-wallet cap (2 in the work order), name and price.

## Rebuilding the dataset

```bash
python3 tools/build_incidents.py      # re-verify every transaction, write INCIDENTS.md + incidents/verified.json
python3 tools/gen_incident_data.py    # write src/IncidentData.sol from the selection
forge fmt
```

## How a piece is drawn

- Seed `keccak256(abi.encode(txHash, edition))`, one nibble per cell of a
  16 x 16 grid picks one of 16 glyphs; the seed is re-hashed to extend.
- `vulnClass` picks the accent colour, `lossTier` (1 to 5) the fill density
  (about 31, 44, 56, 75, 94 % of cells).
- The fracture (straight or stepped, one of four orientations, plus the slip of
  the far side) comes from the raw `txHash`, so the 8 editions of an incident
  share it and differ only in glyphs.
- Footer: first and last 4 bytes of the hash, and the year.
