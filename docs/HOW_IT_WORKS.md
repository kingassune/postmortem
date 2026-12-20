# From incident list to artwork

How one row of the incident list becomes eight tokens, and how to check every step.
Read this before reviewing `src/`. Nothing here is hand-drawn or stored as an image:
all 2,048 artworks are computed by `src/Renderer.sol` from six fields per incident.

## The chain of custody

```
published write-up            a hash is copied from a fetched article
      |
incidents/researched.json     one record per incident, as researched
      |   tools/build_incidents.py   re-checks every hash on-chain, orders, assigns tiers
      v
incidents/verified.json       "selected" = the 256, in token order; "reserve" = 22 spares
INCIDENTS.md                  the same data as a readable table with per-record notes
      |   tools/gen_incident_data.py
      v
src/IncidentData.sol          256 Incident(...) literals in 8 batches of 32  (generated, do not edit)
      |   IncidentRegistry.seed(batch) x 8, then lock()
      v
IncidentRegistry              on-chain records, append-only, frozen by lock()
      |   Postmortem.tokenURI(id) -> registry.get(id / 8), renderer.render(record, id % 8)
      v
SVG inside JSON inside a data: URI
```

## The six fields

Defined in `src/Types.sol`. These are the only inputs to the art and the metadata.

| Field | Type | Source | What it controls |
|---|---|---|---|
| `txHash` | bytes32 | The incident transaction. Bitcoin txids are stored as the 32 bytes explorers display | Glyphs, fracture, footer text |
| `year` | uint16 | UTC date of the block | Footer text, Year attribute |
| `vulnClass` | uint8, 0-7 | Editorial classification | Accent colour, Class attribute |
| `lossTier` | uint8, 1-5 | Loss in USD, bucketed | How full the grid is, Loss Tier attribute |
| `chainId` | uint32 | Chain of the transaction. 0 means Bitcoin (this project's convention) | Chain attribute, `0x` prefix in footer |
| `label` | string | Plain factual name, at most 64 printable ASCII characters | Token name, Incident attribute |

## The list

- 256 incidents: 34 historical ones that are not on the rekt.news leaderboard, in date
  order (ids 0-33), then 222 leaderboard incidents in order of loss (ids 34-255).
- `tokenId = incident * 8 + edition`. Incident 17 (The DAO) is tokens 136-143.
- Inclusion rule: the transaction must exist on the stated chain, have succeeded, and sit
  in a block dated as stated. `tools/build_incidents.py --recheck` repeats that check for
  every record through public RPC nodes (mempool.space for Bitcoin). No keys needed.
- Class ids: 0 reentrancy, 1 oracle manipulation, 2 access control, 3 bridge, 4 logic
  error, 5 key compromise, 6 flash loan, 7 other.
- Tier: 1 under $3M, 2 under $10M, 3 under $40M, 4 under $150M, 5 above. Records with no
  USD figure fall to tier 1.
- Entries that could not be used, and why, are listed at the end of `INCIDENTS.md` and in
  `incidents/research_dropped.json`.

## How a piece is drawn

Canvas 1000 x 1000, background `#0b0b0d`. A 16 x 16 grid of 50 px cells sits at (100,100)
over a faint dot pattern. Everything below is in `Renderer.render`.

1. **Seed.** `seed = keccak256(abi.encode(txHash, edition))`, edition 0-7.
2. **Glyphs.** Each cell takes one 4-bit nibble from the seed: nibble `n` is
   `(seed >> (n * 4)) & 15`, row by row. After every 64 cells the seed is hashed again
   (`keccak256(abi.encode(seed))`) to get the next 64 nibbles. Nibble 0 is an empty cell;
   1-15 pick one of fifteen shapes defined once in `<defs>` (ids `a` to `o`: bars, dot,
   cross, four corners, block, ring, two slashes, double bar, small square, half block)
   and placed with `<use>`.
3. **Density.** A second stream, starting at `keccak256(abi.encode(seed, "density"))` and
   re-hashed the same way, gives each cell another nibble. The cell is drawn only if that
   nibble is below the tier's threshold: 5, 7, 9, 12, 15 for tiers 1 to 5, so roughly
   31%, 44%, 56%, 75%, 94% of cells. Bigger losses give fuller grids.
4. **Colour.** One accent per class: `#ff3b3b`, `#ffb000`, `#b388ff`, `#29b6f6`, `#39ff14`,
   `#ff4fa3`, `#00e5c7`, `#d0d0d0` for classes 0-7.
5. **Fracture.** Read from the raw `txHash`, not the seed, so all eight editions of an
   incident share it:
   - byte 0, bits 0-1: the whole field is rotated by that many quarter turns
   - byte 0, bit 2: stepped break along grid lines, or a straight diagonal
   - bytes 1-2: where the break starts and ends (columns 3-13 if stepped, 150-650 px if diagonal)
   - byte 3: sideways slip of the far side, 6-16 px
   - byte 4: vertical slip, 8-24 px, sign from the low bit
   Cells on the far side of the break are shifted by the slip and drawn at 42% opacity;
   the near side is at 95%. The break itself is a 3 px `#ececec` line. In diagonal mode
   the cell the line passes through is left empty.
6. **Footer.** `> 0x` + first 4 bytes + `...` + last 4 bytes of the hash on the left
   (no `0x` when `chainId` is 0), the year on the right in the accent colour.

So across an incident's eight editions the colour, density, fracture and footer are the
same and the glyphs differ. Across incidents everything differs.

Constraints the output must meet, all asserted in tests: under 12,000 bytes, no external
fonts, no scripts, no `<image>`, no external references.

## Metadata

`Postmortem.tokenURI(id)` returns `data:application/json;base64,...` holding:

- `name`: `<collection name> #<id>: <label>`
- `description`: fixed text, no promises of value
- `attributes`: Incident, Year, Class, Loss Tier, Chain, Edition (1-8)
- `image`: `data:image/svg+xml;base64,` + the SVG above

## Worked example

Incident 17, The DAO. Record: hash `0x0ec3f248...5263790b`, year 2016, class 0
(reentrancy), tier 4, chain id 1.

- Tokens 136-143.
- Colour `#ff3b3b`, threshold 12 (about 75% of cells drawn).
- Fracture from byte 0 = `0x0e` = binary 1110: rotation 2 quarter turns, stepped break.
  Bytes 1-2 = `0xc3`, `0xf2`: columns 3 + 195 % 11 = 11 and 3 + 242 % 11 = 3.
  Byte 3 = `0x48`: slip dx = 6 + 72 % 11 = 12. Byte 4 = `0x8a`: dy = 8 + (69 % 17) = 9, even, so +9.
- Footer `> 0x0ec3f248...5263790b` and `2016`.
- Token 136 uses `keccak256(abi.encode(hash, 0))` for glyphs, token 137 uses edition 1, and so on.

A reviewer can confirm this by rendering it and reading the SVG: the field group should
carry `rotate(180 500 500)` and the far side `translate(12 9)`.

## How to see all of it

```bash
forge script script/ContactSheet.s.sol            # edition 1 of all 256, to art/contact-sheet.html
EDITION=3 forge script script/ContactSheet.s.sol  # another edition (0-7)
forge test --threads 2                            # includes tokenURI for all 2,048 ids
```

`art/contact-sheet.html` in the repo is the committed output for edition 1. Each image in
it is byte-for-byte what the Renderer returns for that incident's real hash.

## What is editorial and what is mechanical

Mechanical, reproducible from the chain: hash, year, chain id, and everything the
Renderer does with them.

Editorial, chosen by people: which incidents are in, which transaction stands for a
multi-transaction incident, the class, the loss figure behind the tier, the tier cut-offs,
and the label. `docs/REVIEW_BRIEF.md` lists where these are weakest.
