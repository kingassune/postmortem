# POSTMORTEM (working title)

Fixed-supply ERC-721 collection on Base. Every image is generated and stored
fully on-chain, drawn from the public transaction hash of a historic smart
contract exploit. It is a visual record of incidents. Nothing in this repo
reproduces attack code.

Spec: [`WORK_ORDER.md`](WORK_ORDER.md). Art is CC0, code is MIT.

## Status

| Milestone | State |
|---|---|
| 1. Renderer prototype + contact sheet | done, look approved by owner 2026-12-18 |
| 2. Incident list (`INCIDENTS.md`) | 32 selected by owner rule (rekt leaderboard + historical), awaiting sign-off |
| 3. Contracts and tests | `Renderer.sol` only |
| 4. Base Sepolia deploy | not started |
| 5. Mint page | not started |
| 6. Mainnet package | not started |

## Contact sheet

```bash
forge script script/ContactSheet.s.sol   # no chain, no keys
open art/contact-sheet.html
```

The sheet calls the real `src/Renderer.sol`, so what you see is byte-for-byte
what `tokenURI` will embed. All hashes in it are placeholders
(`keccak256("POSTMORTEM placeholder", i)`), not real transactions.

## How a piece is drawn

- Seed `keccak256(abi.encode(txHash, edition))`, one nibble per cell of a
  16 x 16 grid picks one of 16 glyphs; the seed is re-hashed to extend.
- `vulnClass` picks the accent colour, `lossTier` (1 to 5) the fill density
  (about 31, 44, 56, 75, 94 % of cells).
- The fracture (straight or stepped, one of four orientations, plus the slip of
  the far side) comes from the raw `txHash`, so the 8 editions of an incident
  share it and differ only in glyphs.
- Footer: first and last 4 bytes of the hash, and the year.
