# Event narratives for the proposed historical edition

This folder answers items 3 and 5 of `creative/INDEPENDENT_REVIEW.md`: a short, source-backed account of
each archived event. Before this pass only the three pilot records in `creative/HISTORICAL_PILOT.json`
had one; the other 253 rows carried a label, a date and a network.

It is a research record, not a verdict. Each summary says what published sources report about the event.
It does **not** say that the transaction reference engraved on a plate is the right transaction for that
event; that relationship is reviewed separately (`creative/review/`). No record here has been approved by
an independent human reviewer or by the artist.

## What is here

| File | Content |
|---|---|
| `batch-01.json` … `batch-16.json` | 253 records, 16 archive rows per file (rows 18, 19 and 21 are the pilot records and are not restated). |
| `README.md` | This note. |
| `../../tools/check_narratives.py` | Validator (Python 3 standard library). |

Each record is keyed like the pilot: `original_row` (1-based archive row), `fingerprint` (the archive
transaction reference without `0x`), `original_svg_sha256`, and `id` (the same `H-<first 16 hex>` id the
builder assigns). It adds:

- `name`, `type`, `summary` (2-4 sentences), `significance` (the lesson, one sentence) — same fields and tone as the pilot.
- `sources`: `label`, `url`, `publisher`, `accessed`, `kind` (`primary` = the affected party's own report, `official` = court, regulator, prosecutor or law-enforcement document, `independent` = reporting or analysis) and `supports` (what that page supports).
- `confidence`: `high`, `medium` or `low` (see below).
- `contested`: where sources differ on dates, amounts or what happened. `null` if nothing differed.
- `archive_discrepancy`: where sources suggest the archive's own label, date, network, class or loss figure is wrong or needs qualifying. The archive row is **not** changed; the note only records it.
- `evidence_status`: the pilot's wording, "Event summary corroborated by cited publications; exact transaction role not independently reverified."
- There is deliberately no `interpretation` field. That is the artist's text.

A row with no reliable source would be a `pending` record with a reason instead of a summary. This pass
ended with none, but the format and the validator support it and a visible gap remains the correct
result whenever a source cannot be found.

## Sourcing standard

- Nothing was written from memory. Every cited page was fetched on the `accessed` date, and only pages that loaded and supported the text are listed.
- Preferred: the affected party's own post-incident report or an official document, plus one independent corroboration.
- `high`: at least two sources on different sites, one of them primary or official. `medium`: two independent sources, or one primary alone. `low`: a single independent source, or sources that disagree on essentials.
- Amounts are the source's figure with a qualifier ("about"); disagreement goes in `contested`.
- No personal names. Attribution to a state-linked group appears only in the form "attributed by <agency type> to …" and only where an official document was read (rows 37, 38, 43, 67, 79).
- Effects, consequences, accountability and lessons only: no addresses, hashes, code or step-by-step description of an attack.
- No language about value or collectability.

## Result of this pass (2026-12-20)

| | Records |
|---|---|
| Pilot records (unchanged) | 3 |
| Narrated, high confidence | 40 |
| Narrated, medium confidence | 203 |
| Narrated, low confidence | 10 |
| Pending | 0 |
| **Total rows** | **256** |

648 source citations across 111 sites; 195 records carry a `contested` note and 84 an
`archive_discrepancy` note. Print them all with `python3 tools/check_narratives.py --list`.

### Low-confidence records

| Row | Label | Why |
|---|---|---|
| 23 | Proof of Weak Hands Coin | Two individual or vendor blog posts only; neither gives an exact date. |
| 32 | Eminence | Single source (rekt.news). |
| 92 | StableMagnet | Single source; no account of arrests or recovery could be fetched. |
| 131 | Value DeFi (5 May 2021) | Single source (rekt.news); the project's own report refused the fetch. |
| 143 | Platypus Finance | Single source (rekt.news). |
| 190 | Makina | Single source (rekt.news), which gives two different dates. |
| 192 | Voltage Finance / Ola Finance | Single source (rekt.news). |
| 193 | DAO Maker (Sep 2021) | Single source; other reporting under this name covers a different, earlier event. |
| 250 | Uniswap V3 UNI-USDT Misplaced Liquidity | Single source; a user error, not a breach. |
| 251 | Growth DeFi | Single source; incident day not stated. |

### Known limits — read before relying on this

1. **Most records are medium, not high.** Only 47 of 253 cite a primary or official source. Project reports hosted on Medium and mirror.xyz, and pages on fbi.gov, certik.com, blockworks.co and several news sites, refused automated fetches, so those reports are cited only as other outlets describe them.
2. **Heavy reliance on one outlet.** rekt.news is cited in 221 records (it is the sole source in 8, all `low`). It is never the only basis for `high`. A reviewer should treat agreement between rekt.news and a news site that may have drawn on it as weaker than two independent accounts.
3. **Search budget.** The session's web-search allowance ran out part-way. Later rows in several batches were sourced from pages reached by direct URL or by links inside pages already read, without a fresh search for better sources. This is the main reason for the `low` rows.
4. **Archived copies.** Nine citations are web.archive.org captures (old exchange notices in rows 3, 7, 8, 13, 17, 20; FBI press releases in rows 67 and 79), because the live pages are gone or refuse automated fetches. Rows 13, 17, 20, 67 and 79 are `high` on that basis; if archived captures are not accepted as primary, they drop to `medium`.
5. **How pages were read.** Most pages were read through a fetch tool that returns an extract of the page, not the raw text. A human reviewer should open the links.
6. **Community list.** Twelve of the 2011-2014 records cite the bitcointalk "List of Major Bitcoin Heists"; for rows 7, 8, 10 and 12 it is the only source for the amount or exact date.
7. **Editor's spot-check.** 35 records (about 1 in 7, at least two per batch) were re-opened against a cited source after writing: rows 9, 13, 15, 22, 26, 35, 36, 37, 52, 61, 67, 74, 75, 84, 89, 104, 118, 127, 135, 138, 144, 152, 154, 167, 172, 184, 192, 205, 211, 223, 226, 230, 239, 250, 254. No factual error was found; this is a sample, not a full second read.

## Checking

```
python3 tools/check_narratives.py            # must end with PASS
python3 tools/check_narratives.py --list     # also prints pending, contested, discrepancy and low rows
python3 tools/check_narratives.py --names    # lists capitalised phrases for a manual check for personal names
```

The validator checks: all 256 rows are narrated, pilot or pending; labels, networks, dates, fingerprints
and original SVG digests agree with `incidents/verified.json` and `art/contact-sheet-v1.html`; required
fields; at least one source per narrated record and the source rules for each confidence level; length
limits; and banned content (value language, addresses or code, step-by-step wording, unattributed group
names, and capitalised phrases shaped like a personal name). A phrase that is flagged but is an
organisation, not a person, can be listed one per line in `creative/narratives/reviewed-phrases.txt`
(not needed so far). The name check is a heuristic; it does not replace reading the text.

## Rebuilding the archive with the narratives

`creative/build-archive.cjs` takes `node creative/build-archive.cjs <outdir> [staged-rows-dir]`. The
optional second argument is a directory of archive **rows** (label, date, fingerprint, original SVG), not
of narratives: the builder takes event histories only from `creative/HISTORICAL_PILOT.json`, matched by
fingerprint. So, as committed, the builder cannot read this folder, and a normal build still reports
3 source-checked summaries. Neither the builder nor the pilot file was changed in this pass.

To see the edition with the narratives without touching either file, build from a scratch copy in which
the pilot file is replaced by an export of pilot + narratives in the pilot's own format:

```
T=$(mktemp -d); mkdir -p $T/creative $T/incidents $T/art
cp creative/build-archive.cjs creative/index.html creative/archive-plate.js creative/archive.html $T/creative/
cp incidents/verified.json $T/incidents/ ; cp art/contact-sheet-v1.html $T/art/
python3 tools/check_narratives.py --export-pilot=$T/creative/HISTORICAL_PILOT.json
node $T/creative/build-archive.cjs <outdir>
```

Verified on 2026-12-20: the trial build prints `PASS … 256 source-checked event summaries`. Record ids,
original SVG digests and all 2,048 art-body digests are identical to the normal build. The 2,024 plate
digests of the 253 newly narrated rows change, because each plate's description embeds the record status
("Event summary source-checked; exact transaction relationship pending independent review." instead of
"Original archive listing…"). The read-aloud transcript for those rows then uses `summary` and
`significance`.

Adopting the narratives in the real build is an owner decision: either the builder learns to read this
folder, or the reviewed records are merged into the pilot file. Until then they are a ledger beside the
edition, not part of it.

## Corrections of 2026-12-21 (owner-approved list changes)

`incidents/verified.json` was corrected and the original list is frozen in `incidents/verified-v1.json`. The archive edition and its
narratives still describe the original 256 rows; the site and the validator now match narratives to incidents by **fingerprint**.

- Records written against an original row keep that row's original label in `original_label` (checked against `verified-v1.json`). The site shows the current label from `verified.json`.
- `batch-17.json` holds records for the three rows added after the freeze (rows 89 Sturdy Finance, 110 Moby Trade, 250 Tornado Cash Governance). They have no original artwork, so `original_svg_sha256` is `null`.
- The three narratives of the replaced rows (89 Aave wstETH, 110 Snowdog, 250 Uniswap V3 UNI-USDT) are kept for the archive and carry an explicit `retired` object (`date`, `reason`, `replaced_by_row`). They are not shown on the site, and the validator and `tools/build_site_data.py` count them as retired instead of ignoring them.
- `archive_discrepancy` notes that the corrections resolved were reworded to say what was corrected, or set to `null` (rows 29, 104, 127, 152, 166, 239); row 24, 101 and 216 were reworded; the `contested` note of row 40 now describes the old figure as the first listing.

## Corrections

Do not overwrite a record silently. Change the text, add or replace the source, and note the correction
in the commit message; keep `contested` and `archive_discrepancy` notes even after a figure is settled.
