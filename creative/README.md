# POSTMORTEM — Creative laboratory v0.6

This isolated work package implements the first exploratory phase of the [master plan](../docs/POSTMORTEM_MASTER_PLAN.md). It uses synthetic fingerprints, not incident records. No changes are made to the project's original renderer, contracts, dataset, or approved gallery.

## Review the art
Open `index.html` locally in a modern browser. It is standalone: no build, network connection, wallet or account is needed. Choose one of five visual studies, compare eight readings, select a family from the 16 × 16 Atlas, rearrange it by fracture geometry, enlarge one work and export SVG studies.

## Design choices
- Fixed 16 × 16 glyph field and family-dependent fracture geometry.
- Five visual languages: Forensic, Material, Residual, Strata (architectural bands), and Monolith (etched monumental planes).
- Eight independent artistic treatments of density, drift, void, echo and reconstruction.
- Family geometry remains stable across a reading suite; choices are aesthetic and do not represent severity, historical truth or financial impact.
- All 256 study fingerprints are deterministic synthetic inputs. The PRNG is not a cryptographic generator.
- SVG export is for conservation and exhibition experimentation. Atlas is an exhibition composition, not an additional edition.

## Validation
Run `node creative/test-renderer.cjs` from the repository root (Node and Python 3 required; no new dependencies). The script checks JavaScript syntax, deterministic generation, uniqueness of all 256 fingerprints and 10,240 SVG composition bodies, and strict XML well-formedness via Python's parser. Representative SVGs were also rasterized for visual inspection with libvips.

Renderer and DOM-model tests pass. Desktop preview verified the Monolith plate selection, style switching and catalogue handoff. After incremental thumbnail painting was added, the desktop Atlas wall toggle worked in both directions and visible tiles rendered. Full mobile and print QA remain open. Do not treat the prototype as a production gallery. Open Historical archive for three documented pilot events, original artwork and archive-derived upgrades; see HISTORICAL_UPGRADE.md and HISTORICAL_PILOT.json. Open Exhibition edit for 12 curated studies across three thematic rooms, local review choices and exportable records. Open Monolith for the six-plate sequence and conservation manifest. Open the reading room for eight catalogue plates, print layout and suite manifest. See [completion plan](COMPLETION_PLAN.md). The next step is artist review of the visual direction, then independent historical review under the proposed [archive policy](ARCHIVE_POLICY.md) and exhibition planning under the [catalogue brief](CATALOGUE.md).

## Complete historical edition (proposed)
Run `node creative/build-archive.cjs creative/generated` from the repository root. Open the generated archive.html through a local static server. See [independent review handoff](INDEPENDENT_REVIEW.md) for the complete archival and storytelling review criteria. Each proposed plate visibly contains the full original transaction reference, with metadata and provenance export. All 256 original works remain unchanged; the complete 2,048-plate visual edition is pending historical and artist approval.

## Forensic studies and cultural memory (experimental)
The same offline archive build also produces `directions.html` (four approaches) and `culture.html` (three history-informed approaches), each comparing three archival pilot records. The 21 proposed studies are separate from the existing 2,048 historical plates and require artist review. See [cultural and visual direction brief](CULTURAL_DIRECTION.md). From the repository root, run `node creative/test-cultural-studies.cjs creative/generated` after the build to verify determinism, full reference engraving, and metadata. These prototypes are read-only art and archival exhibits.
