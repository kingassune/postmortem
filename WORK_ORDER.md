# WORK ORDER: Fully On-Chain Exploit Art Collection

Working title: **POSTMORTEM** (owner may rename before deploy)

## 1. What we are building

A small, fixed-supply ERC-721 collection where every image is generated and
stored fully on-chain. Each piece is drawn from the public transaction hash of
a historic smart contract exploit. No IPFS, no server, no off-chain metadata.

The artist is a security researcher. The work is a visual record of incidents,
not a how-to. Nothing in this repo reproduces attack code.

## 2. Fixed decisions

| Item | Value |
|---|---|
| Chain | Base mainnet (test on Base Sepolia) |
| Standard | ERC-721 + ERC-2981 royalties (5%) |
| Supply | 256 total: 32 incidents x 8 editions each |
| Artist reserve | 26 tokens, minted to owner at deploy |
| Mint | Fixed price, max 2 per wallet, no allowlist |
| Upgradeability | None. No proxy. Nothing mutable after lock |
| Toolchain | Foundry, Solidity ^0.8.24, OpenZeppelin or Solady |
| License | Art CC0, code MIT |

Owner still has to decide: final name, mint price, the 32 incidents.
Leave these as constructor arguments or constants marked `// OWNER DECISION`.

## 3. Contracts

### `Postmortem.sol` (ERC-721)
- `mint(uint256 qty)` payable. Enforces price, supply cap, per-wallet cap.
- Token ID maps to incident and edition: `incident = id / 8`, `edition = id % 8`.
- `tokenURI(id)` returns `data:application/json;base64,...` containing name,
  description, attributes, and `image` as `data:image/svg+xml;base64,...`.
- `withdraw()` sends balance to owner. Owner only.
- No function may change art, metadata, supply, or price after `lock()`.

### `IncidentRegistry.sol`
- Stores 32 records: `bytes32 txHash`, `uint16 year`, `uint8 vulnClass`,
  `uint8 lossTier`, `uint32 chainId`, `string label`.
- Seeded once by owner, then `lock()` makes it permanently read-only.
- Emits an event per record so the dataset is auditable.

### `Renderer.sol`
- Pure/view. Input: incident record + edition. Output: SVG string.
- Set once on the ERC-721, then frozen by `lock()`.

## 4. Art algorithm

Seed: `keccak256(abi.encode(txHash, edition))`.

- **Canvas:** 1000 x 1000 viewBox, dark background, monospace terminal feel.
- **Glyph field:** 16 x 16 grid. Each cell reads one nibble of the seed
  (re-hash to extend) and picks one of 16 simple shapes: bar, corner, dot,
  cross, empty, and so on. Shapes are basic SVG primitives only.
- **Palette:** chosen by `vulnClass` (reentrancy, oracle manipulation, access
  control, bridge, logic error, key compromise, flash loan, other). One accent
  colour per class on a near-black base.
- **Fracture:** one diagonal or stepped break line through the grid. Position
  and angle come from the raw `txHash`, so all 8 editions of an incident share
  the same fracture and differ in glyphs.
- **Density:** `lossTier` (1 to 5) controls how many cells are filled.
- **Footer text:** first and last 4 bytes of the tx hash, and the year.

Constraints: SVG under 12 KB, no external fonts, no scripts, no `<image>`,
no protocol logos or brand marks anywhere in the art.

## 5. Metadata attributes

`Incident` (label), `Year`, `Class`, `Loss Tier`, `Chain`, `Edition` (1 to 8).

Labels are plain factual names. Description text must not promise value,
returns, or utility.

## 6. Incident dataset

- Produce `INCIDENTS.md` with 40 candidates (owner picks 32).
- For each: label, chain, date, tx hash, vuln class, approximate loss, and
  two independent source links (a block explorer plus a published postmortem).
- Do not guess or recall a hash from memory. Every hash must be confirmed on a
  block explorer. Anything unverified is dropped.
- STOP for owner sign-off on this list before seeding the registry.

## 7. Tests (Foundry)

- Supply cap, per-wallet cap, price, reserve mint, withdraw access.
- `tokenURI` for all 256 IDs decodes to valid JSON and well-formed SVG.
- Determinism: same inputs always give the same SVG.
- After `lock()`, every setter reverts.
- Royalty info returns 5% to the owner.
- Fuzz `mint` quantities and callers.
- Gas report for `mint` and an `eth_call` size check on `tokenURI`.

## 8. Milestones (stop for review after each)

1. **Renderer prototype.** Script that renders all 256 pieces to a single
   `contact-sheet.html` using placeholder hashes. Owner reviews the look.
2. **Incident list.** `INCIDENTS.md` for sign-off.
3. **Contracts and tests.** All green, coverage report included.
4. **Base Sepolia deploy.** Verified source, contact sheet regenerated from
   live `tokenURI` calls.
5. **Mint page.** One static page (viem/wagmi): connect, mint, view token.
   No tracking scripts.
6. **Mainnet package.** Deploy script and a step-by-step runbook.

## 9. Guardrails

- The agent never handles private keys or seed phrases. Mainnet deploy and
  any transaction that spends funds is run by the owner from his own wallet.
- Testnet deploys use a throwaway key generated for this project only.
- No exploit code, proof-of-concept, or attack reproduction in the repo.
- No real people's names or faces. No third-party logos or trademarks.
- No marketing copy that implies investment value.
- No new dependencies beyond the toolchain above without asking.

## 10. Definition of done

- Verified contracts on Base Sepolia, all tests passing.
- Owner-approved contact sheet rendered from on-chain `tokenURI`.
- `lock()` demonstrated on testnet with setters reverting.
- Runbook for mainnet deploy that the owner can follow alone.
