# From incident list to artwork

How one row of the incident list becomes eight tokens, and how to check every step.
Read this before reviewing `src/`. Nothing here is hand-drawn or stored as an image:
all 2,048 artworks are computed by `src/Renderer.sol` from the six fields of an incident record.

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

Defined in `src/Types.sol`. These are the only inputs to the art and the metadata. The art
reads all six: class and tier shape the drawing, the hash decides almost everything else, and
`chainId` only decides whether the footer shows `0x` in front of the id.

| Field | Type | Source | What it controls |
|---|---|---|---|
| `txHash` | bytes32 | The incident transaction. Bitcoin txids are stored as the 32 bytes explorers display | Composition, fracture, surfaces, slices and the 64 bars of the footer; the id printed in the footer |
| `year` | uint16 | UTC date of the block | The palette era and the struck-out year in the drawing; Year attribute |
| `vulnClass` | uint8, 0-7 | Editorial classification | The form of the break; Class attribute |
| `lossTier` | uint8, 1-5 | Loss in USD, bucketed | The size of the block and the tally; Loss Tier attribute |
| `chainId` | uint32 | Chain of the transaction. 0 means Bitcoin (this project's convention) | Chain attribute, `0x` prefix in footer (and nothing else in the art) |
| `label` | string | Plain factual name, at most 64 printable ASCII characters | The caption in the footer, token name, Incident attribute |

## The list

- 256 incidents: 34 historical ones that are not on the rekt.news leaderboard, in date
  order (ids 0-33), then 222 leaderboard incidents in order of loss (ids 34-255).
- `tokenId = incident * 8 + edition`. Incident 17 (The DAO) is tokens 136-143. Ids are not
  handed out in that order: see "Mint order" below.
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

The artwork is called "Raw + glitch II". Its specification is `art/reference/rawglitch2.js`, a
JavaScript file that uses whole numbers only. `src/Renderer.sol` is a port of that file and
must return the same bytes; the test suite checks this for all 2,048 tokens (see "How the
port is checked" below). The two earlier artworks are kept for the record and are not
deployed: the glyph grid in `src/legacy/RendererV1.sol` and the first "Raw + glitch" in
`src/legacy/RendererV2.sol` (specification `art/reference/rawglitch.js`).

Canvas 1000 x 1000, with a dark 60-high footer along the bottom. The picture is one large
block of coloured slabs, split left and right by a fracture, drawn as if extruded.

1. **Random stream.** The 32-byte hash is folded into one 32-bit seed (start at `0x811c9dc5`;
   for each of the eight 4-byte words: xor it in, multiply by `0x01000193`, keep 32 bits). A
   small generator (mulberry32) then gives a stream of 32-bit numbers, and "pick 0 to n-1" is
   `number * n / 2^32` rounded down. The edition is not part of the seed, so all eight
   editions of an incident draw the same numbers in the same order up to the slabs.
2. **What each field of the record controls.**

   | Field | Effect |
   |---|---|
   | `lossTier` | Size of the block: half-width 190, 270, 365, 455, 600 for tiers 1 to 5. Tier 1 is a small object in a field, tier 5 overruns the plate. Also the tally (see 6) and the depth of the extrusion |
   | `vulnClass` | The form of the break: 0 the block contains itself (two smaller copies), 1 the halves disagree (the right side has its own rows, shifted), 2 a doorway cut at the fracture, 3 a span over a void (every row but one is pushed away), 4 interlocking teeth (rows alternate in and out), 5 a bore through the block, 6 a mass on a point (the block narrows toward one end), 7 rubble (slabs are skewed and scattered) |
   | `year` | The palette era (before 2016, 2016-2019, 2020-2021, 2022-2023, 2024 and later; an era offers four of the twelve palettes and the stream picks one) and the year written in the drawing, struck out |
   | `txHash` | Everything else |
   | `label` | The caption in the footer |
3. **Fracture and rotation.** Read straight from hash bytes 0-2 and the block's centre:
   - byte 0, bits 0-1: the whole block is rotated by that many quarter turns
   - byte 0, bit 2: stepped break (four steps), or a straight line
   - bytes 1-2: where the line starts and ends along the block
   The centre of the block, its aspect and its edge profile come from the first numbers of the stream.
4. **Rows and slabs.** The block is cut into 4 to 8 rows of random weight (class 1 gives the
   right side 3 to 10 rows of its own). Each row has a slab on each side of the fracture. For
   each slab the stream gives eight numbers: jitter for the two outer corners, a tone, a
   surface texture, a keep number, two surface seeds and a skew. All of them are drawn
   whether or not the slab is later left out, so leaving a slab out does not change any other
   slab. A slab is drawn as two extruded faces and the face itself (56% ink, 44% mid; accent
   only for the one slab the Anomaly reading displaces), then a surface, if the slab is wide and
   tall enough: ledger lines, redaction bars, ticks, etched lines, halftone, a row of character
   cells read from the hash, or plain.
5. **Reading.** The edition changes how the same block is shown:

   | Edition | Reading | What is different |
   |---|---|---|
   | 1 | Integrity | the block is whole; one slice of glitch |
   | 2 | Anomaly | one slab is pushed sideways and drawn last, in the accent colour; three slices |
   | 3 | Fracture | the two sides are pushed apart and each slab is moved; thicker fracture line; six slices, stronger displacement |
   | 4 | Absence | one whole side is missing |
   | 5 | Residue | only remnants beside the fracture remain, and 26 specks of dust around the block |
   | 6 | Echo | the outline of the block is repeated three times, displaced |
   | 7 | Reconstruction | drawn as wireframe, with five stitches across the fracture |
   | 8 | Memory | ground and ink swap, and the plate is cut into horizontal bands |
6. **Hand marks.** The year in large type with a strike through it (drawn as strokes, not text),
   a tally of marks (as many as the tier, up to four, plus a diagonal at tier 5, on a box from
   tier 3), placed in the corner away from the block after rotation. Positions come from hash
   bytes 8-21.
7. **Glitch.** From hash bytes 20-31: horizontal slices of the picture (1 to 6, by edition) are
   shifted sideways. The whole picture also passes through two SVG filters: a displacement
   that roughens every edge (its noise seed is hash byte 0 plus 1, and its strength pulses on
   a 7-second loop in editions 2 to 8) and a red/cyan colour split.
8. **Footer.** 64 bars, one per hex digit of the hash; eight small boxes with the current
   edition crossed; the label; the full transaction id in lowercase, with `0x` in front or
   without it when `chainId` is 0 (Bitcoin); and the reading in capitals.

So across an incident's eight editions the palette, block, fracture, rotation, hand marks,
slices' positions and footer are the same and the reading differs. Across incidents everything
differs.

Constraints the output must meet, all asserted in tests: under 16,000 bytes (the largest of
the 2,048 real tokens is 12,206; the renderer's buffer is 20,000 bytes and every write is
bounds-checked, so an oversize plate reverts instead of corrupting memory), well-formed, no
scripts, no `<image>`, no external fonts, and no reference to anything outside the image.
The image does contain `<style>`, `<filter>`, `<animate>`, `<clipPath>` and `<use href>`; the
tests check that every `href` and `url()` points at an id inside the same SVG and that the only
URL is the SVG namespace on the root element.

### How the port is checked

```bash
node tools/gen_art_vectors.js        # reference -> test/vectors/art-digests.json (2,048 SHA-256 digests)
forge test --threads 2               # contracts render all 2,048 and compare digests
node tools/gen_art_vectors.js --svg 136 > dao.svg    # the reference SVG for one token, to look at or diff
```

`test_artMatchesReference_all2048` renders every token through the registry and the
renderer and compares the SHA-256 with the reference's. The eight `test_tokenURIs_*` sweeps
make the same comparison on the image decoded out of `tokenURI`. If the reference or the
incident list changes, regenerate the digest file with the one command above; a stale file
fails the tests. The generator feeds the reference the hash, year, chain id, class id,
suggested tier and label of each record in `incidents/verified.json`.

## Metadata

`Postmortem.tokenURI(id)` returns `data:application/json;base64,...` holding:

- `name`: `<collection name> #<id>: <label>, <Reading>`, for example `POSTMORTEM #136: The DAO, Integrity`
- `description`: fixed text, no promises of value, ending the first sentence with the full
  transaction reference the art is drawn from (`0x`-prefixed, or bare for chain id 0)
- `attributes`: Incident, Year (a string), Class, Loss Tier, Chain, Edition (1-8), Reading (Integrity,
  Anomaly, Fracture, Absence, Residue, Echo, Reconstruction, Memory)
- `image`: `data:image/svg+xml;base64,` + the SVG above

`Postmortem.contractURI()` (ERC-7572) returns a data URI with the collection `name`, a plain
`description` and an `image`, which is edition 1 of incident 17 (`COVER`), straight from the renderer.

The collection name and symbol are checked when the contract is created: 1 to 64 printable
ASCII characters, none of `" \ < > &`. The name goes into the JSON unescaped, so a name that
broke it could not be repaired afterwards.

## Mint order

Ids are not minted 0, 1, 2, ... A fixed public function, `Postmortem.idAt(position)`, maps
mint position 0..2047 to a token id; it is a bijection, so every id appears exactly once.
`mint` takes positions in order and skips ids that are already held (the reserve).
`nextIds(qty)` shows which ids the next mints would get. The purpose is variety: neighbours in
the order are almost never editions of the same incident (fewer than 40 of 2,047 pairs, where
sequential order gives 1,792). It is not a secret and not a lottery: anyone can read the
order, see what the next mint receives, and time their mint. The per-wallet cap of 2 counts
addresses; it does not stop one person using many wallets.

## Worked example

Incident 17, The DAO. Record: hash
`0x0ec3f2488a93839524add10ea229e773f6bc891b4eb4794c3337d4495263790b`, year 2016, class 0
(reentrancy), tier 4, chain id 1.

- Tokens 136-143: Integrity, Anomaly, Fracture, Absence, Residue, Echo, Reconstruction, Memory.
  Token 136 is named `POSTMORTEM #136: The DAO, Integrity`.
- Rotation and fracture from byte 0 = `0x0e` = binary 1110: bits 0-1 give 2 quarter turns, so the
  block group carries `rotate(180 500 470)`; bit 2 is set, so the break is stepped. Token 136's
  line is `M424 39V267H429V472H435V676H441V905`. The displacement noise seed is 14 + 1 = 15.
- Year 2016 falls in the second era (2016-2019), which offers palettes 2 to 5; the stream picks
  palette 5: ground `#121212`, ink `#efe6d2`, mid `#d92b1e`, accent `#f5c518`.
- Tier 4 is a large block (half-width 455). Class 0 adds two smaller copies of the block inside
  it: `translate(235 259) scale(.45)` and `translate(343 377) scale(.20)`.
- Hand marks: the year sits at `translate(52 791) scale(4)`; the tally has four strokes,
  `M799 806v53M816 809v51M833 807v54M850 812v48`, on a box.
- Glitch of the Integrity reading (one slice): bytes 20, 23, 26 = `0x4e`, `0x4c`, `0xd4` give
  top 40 + (78 * 3) % 840 = 274, height 6 + 76 % 34 = 14, shifted left (byte 26 is even) by 16 + 212 % 76 = 76.
  The clip path is `M0 274h1000v14H0z` and its `<use>` has `x="-76"`.
- Footer of token 136: the 64 bars, the caption `The DAO`, the id `0x0ec3f248...5263790b` in full
  and `INTEGRITY`.
- Sizes of the eight SVGs: 10,121, 10,585, 11,055, 7,302, 9,962, 11,309, 10,547 and 11,024 bytes.

A reviewer can confirm this by rendering it and reading the SVG.

## How to see all of it

```bash
forge script script/ContactSheet.s.sol            # edition 1 of all 256, to art/contact-sheet.html
EDITION=3 forge script script/ContactSheet.s.sol  # another edition (0-7)
forge test --threads 2                            # includes tokenURI for all 2,048 ids and the reference comparison
```

`art/contact-sheet.html` in the repo is the committed output for edition 1. Each image in
it is byte-for-byte what the Renderer returns for that incident's real hash.

## What is editorial and what is mechanical

Mechanical, reproducible from the chain: hash, year, chain id, and everything the
Renderer does with them.

Editorial, chosen by people: which incidents are in, which transaction stands for a
multi-transaction incident, the class, the loss figure behind the tier, the tier cut-offs,
and the label. Class and tier now change the drawing, not just the metadata. `docs/REVIEW_BRIEF.md` lists where these are weakest.
