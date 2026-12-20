# From incident list to artwork

How one row of the incident list becomes eight tokens, and how to check every step.
Read this before reviewing `src/`. Nothing here is hand-drawn or stored as an image:
all 2,048 artworks are computed by `src/Renderer.sol` from three fields per incident (hash, year,
chain id); the other three fields are metadata only.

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
reads `txHash`, `year` and `chainId` and nothing else.

| Field | Type | Source | What it controls |
|---|---|---|---|
| `txHash` | bytes32 | The incident transaction. Bitcoin txids are stored as the 32 bytes explorers display | The whole drawing, and the id printed in the footer |
| `year` | uint16 | UTC date of the block | The year written in the drawing, Year attribute |
| `vulnClass` | uint8, 0-7 | Editorial classification | Class attribute only (not drawn) |
| `lossTier` | uint8, 1-5 | Loss in USD, bucketed | Loss Tier attribute only (not drawn) |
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

The artwork is called "Raw + glitch". Its specification is `art/reference/rawglitch.js`, a
JavaScript file that uses whole numbers only. `src/Renderer.sol` is a port of that file and
must return the same bytes; the test suite checks this for all 2,048 tokens (see "How the
port is checked" below). The first artwork, a glyph grid, is kept in
`src/legacy/RendererV1.sol` for the record and is not deployed.

Canvas 1000 x 1090: a 1000 x 1000 picture over a 90-high dark footer. The picture is a field
of coloured slabs stacked in rows, split left and right by a fracture.

1. **Random stream.** The 32-byte hash is folded into one 32-bit seed (start at `0x811c9dc5`;
   for each of the eight 4-byte words: xor it in, multiply by `0x01000193`, keep 32 bits). A
   small generator (mulberry32) then gives a stream of 32-bit numbers, and "pick 0 to n-1" is
   `number * n / 2^32` rounded down. The edition is not part of the seed, so all eight
   editions of an incident draw the same numbers in the same order.
2. **Fracture.** Read straight from hash bytes 0-2:
   - byte 0, bits 0-1: the whole field is rotated by that many quarter turns
   - byte 0, bit 2: stepped break (four steps), or a straight line
   - bytes 1-2: where the break starts and ends (columns 3-13 of 50 px if stepped, 150-650 px if straight)
3. **Plan.** The first numbers of the stream pick one of four palettes (ground, ink, mid,
   accent, light, line), one of four shapes for the outer edges of the field (two angled,
   one wavy, one stepped), a phase for the wavy edge, and 6 to 9 rows. Each row gets a random
   weight and the rows share the height 115-885 in proportion.
4. **Slabs.** Each row has a slab on each side of the fracture. For each slab the stream
   gives: jitter for the outer edge, a shift, an edge inset, a tone (13% accent, 41% ink,
   46% mid), a retention number 0-99, and 7 to 14 etched lines (position, start, length,
   one of three weights). All of these numbers are drawn whether or not the slab is kept,
   so leaving a slab out does not change any other slab. A kept slab is drawn as two
   extruded faces, the filled slab, its etched lines, and on every other row a short tick.
5. **Reading.** The edition changes how the same plan is shown:

   | Edition | Reading | Gap to the fracture | Slabs kept | What is different |
   |---|---|---|---|---|
   | 1 | Integrity | 4 | all | the field is whole |
   | 2 | Anomaly | 17 plus part of the shift | below 94 | each slab is moved up or down a little |
   | 3 | Fracture | 61 plus the shift | all | the two sides are pushed apart; thicker fracture line |
   | 4 | Absence | 142 | below 93 | a wide empty channel; thinner fracture line |
   | 5 | Residue | 35 | below 53 | no outlines or faces, fills and lines faded |
   | 6 | Echo | 25 | below 84 | a faint displaced copy behind each slab |
   | 7 | Reconstruction | 12 | below 94 | four bridges drawn across the fracture |
   | 8 | Memory | 29 | below 77 | the displaced copy again, with more slabs missing |

   "Slabs kept below N" means a slab is drawn when its retention number is under N. A slab
   that would be narrower than 10 on either edge is also left out.
6. **Hand marks.** From hash bytes 8-16: a tally of 3 to 7 strokes (struck through when
   there are 5 or more), the year in large type with a strike under it, and a crossed box.
7. **Glitch.** From hash bytes 20-31: three horizontal slices of the picture are shifted
   sideways by 18 to 67. The whole picture also passes through two SVG filters: a
   displacement that roughens every edge (its noise seed is hash byte 0 plus 1, and its
   strength pulses on a 7-second loop) and a red/cyan colour split.
8. **Footer.** The reading and edition number (`INTEGRITY 1/8`), then the full transaction
   id in lowercase: with `0x` in front, or without it when `chainId` is 0 (Bitcoin).

So across an incident's eight editions the palette, fracture, rotation, hand marks, slices
and footer id are the same and the reading differs. Across incidents everything differs.

The class and the loss tier are not drawn. They were the colour and the density of the first
artwork; now they are metadata attributes only.

Constraints the output must meet, all asserted in tests: under 12,000 bytes, well-formed, no
scripts, no `<image>`, no external fonts, and no reference to anything outside the image.
The image does contain `<style>`, `<filter>`, `<animate>` and `<use href="#a">`; the tests
check that every `href` and `url()` points at an id inside the same SVG and that the only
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
incident list changes, regenerate the digest file; a stale file fails the tests.

## Metadata

`Postmortem.tokenURI(id)` returns `data:application/json;base64,...` holding:

- `name`: `<collection name> #<id>: <label>`
- `description`: fixed text, no promises of value
- `attributes`: Incident, Year, Class, Loss Tier, Chain, Edition (1-8), Reading (Integrity,
  Anomaly, Fracture, Absence, Residue, Echo, Reconstruction, Memory)
- `image`: `data:image/svg+xml;base64,` + the SVG above

## Worked example

Incident 17, The DAO. Record: hash
`0x0ec3f2488a93839524add10ea229e773f6bc891b4eb4794c3337d4495263790b`, year 2016, class 0
(reentrancy), tier 4, chain id 1.

- Tokens 136-143: Integrity, Anomaly, Fracture, Absence, Residue, Echo, Reconstruction, Memory.
- Fracture from byte 0 = `0x0e` = binary 1110: rotation 2 quarter turns, stepped break.
  Bytes 1-2 = `0xc3`, `0xf2`: columns 3 + 195 % 11 = 11 and 3 + 242 % 11 = 3. The four steps
  sit at columns 11, 9, 6, 3, so the line is `M650 100V300H550V500H400V700H250V900`.
- Seed: the hash folds to `0x72206772`. The first four picks are palette 3 (blue ground
  `#3d86c6`, ink `#141414`, mid `#efe6d2`, accent `#e2301f`, light `#f5c518`), edge shape 1
  (wavy), phase 422, and 6 + 3 = 9 rows. Row weights 993, 681, 685, 913, 1414, 1512, 599,
  1326, 1226 (total 9,349), so the first row is 770 * 993 / 9349 = 81 high.
- Hand marks: byte 8 = `0x24` puts the tally at x = 70 + 36 = 106; byte 9 = `0xad` at
  y = 70 + 173 % 40 = 83; byte 10 = `0xd1` gives 3 + 209 % 5 = 7 strokes, struck through.
  The year `2016` sits at x = 80 + 162 % 620 = 242, y = 945 - 41 % 30 = 934. The crossed box
  is at (820 + 115 % 90, 80 + 246 % 700) = (845, 326).
- Glitch: first slice from bytes 20, 23, 26, 29 = `0x4e`, `0x4c`, `0xd4`, `0x63`: top at
  90 + (78 * 3) % 820 = 324, height 10 + 76 % 40 = 46, moved left (byte 26 is even) by
  18 + 99 % 50 = 67. Noise seed 14 + 1 = 15.
- Footer of token 136: `INTEGRITY 1/8` and `0x0ec3f248...5263790b` printed in full.
- Sizes of the eight SVGs: 8,694, 8,327, 8,684, 7,250, 4,707, 8,436, 8,400 and 8,438 bytes.

A reviewer can confirm this by rendering it and reading the SVG: the field group carries
`rotate(180 500 500)`, the path with `class="f"` is the line above, the first clip path is
`M0 324h1000v46H0z` and its `<use>` has `x="-67"`.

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
and the label. `docs/REVIEW_BRIEF.md` lists where these are weakest.
