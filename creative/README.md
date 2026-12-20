# POSTMORTEM — Creative laboratory v0.1

This isolated work package implements the first exploratory phase of the [master plan](../docs/POSTMORTEM_MASTER_PLAN.md). It uses synthetic fingerprints, not incident records. No changes are made to the project's original renderer, contracts, dataset, or approved gallery.

## Review the art
Open `index.html` locally in a modern browser. It is standalone: no build, network connection, wallet or account is needed. Choose one of three visual studies, compare eight readings, select a family from the 16 × 16 Atlas, rearrange it by fracture geometry, enlarge one work and export SVG studies.

## Design choices
- Fixed 16 × 16 glyph field and family-dependent fracture geometry.
- Three palettized mark-making approaches: Forensic, Material, Residual.
- Eight independent artistic treatments of density, drift, void, echo and reconstruction.
- Family geometry remains stable across a reading suite; choices are aesthetic and do not represent severity, historical truth or financial impact.
- All 256 study fingerprints are deterministic synthetic inputs. The PRNG is not a cryptographic generator.
- SVG export is for conservation and exhibition experimentation. Atlas is an exhibition composition, not an additional edition.

## Validation
Run `node creative/test-renderer.cjs` from the repository root (Node and Python 3 required; no new dependencies). The script checks JavaScript syntax, deterministic generation, uniqueness of all 256 fingerprints and 6,144 SVG composition bodies, and strict XML well-formedness via Python's parser. Representative SVGs were also rasterized for visual inspection with libvips.

Full interactive desktop/mobile browser QA remains open: the local Chromium launcher pointed to an absent executable. Do not treat the prototype as a production gallery. The next step is artist review of the visual direction, then independent historical review under the proposed [archive policy](ARCHIVE_POLICY.md) and exhibition planning under the [catalogue brief](CATALOGUE.md).
