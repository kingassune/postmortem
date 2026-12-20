# POSTMORTEM — Creative laboratory v0.3

This isolated work package implements the first exploratory phase of the [master plan](../docs/POSTMORTEM_MASTER_PLAN.md). It uses synthetic fingerprints, not incident records. No changes are made to the project's original renderer, contracts, dataset, or approved gallery.

## Review the art
Open `index.html` locally in a modern browser. It is standalone: no build, network connection, wallet or account is needed. Choose one of four visual studies, compare eight readings, select a family from the 16 × 16 Atlas, rearrange it by fracture geometry, enlarge one work and export SVG studies.

## Design choices
- Fixed 16 × 16 glyph field and family-dependent fracture geometry.
- Four visual languages: Forensic, Material, Residual, and Strata (architectural bands and layered marks).
- Eight independent artistic treatments of density, drift, void, echo and reconstruction.
- Family geometry remains stable across a reading suite; choices are aesthetic and do not represent severity, historical truth or financial impact.
- All 256 study fingerprints are deterministic synthetic inputs. The PRNG is not a cryptographic generator.
- SVG export is for conservation and exhibition experimentation. Atlas is an exhibition composition, not an additional edition.

## Validation
Run `node creative/test-renderer.cjs` from the repository root (Node and Python 3 required; no new dependencies). The script checks JavaScript syntax, deterministic generation, uniqueness of all 256 fingerprints and 8,192 SVG composition bodies, and strict XML well-formedness via Python's parser. Representative SVGs were also rasterized for visual inspection with libvips.

Renderer and DOM-model tests pass. Desktop browser preview loaded and catalogue style/scale controls worked; subsequent interaction timed out before the new lazy Atlas update was introduced. Full post-update browser, mobile and print QA remain open. Do not treat the prototype as a production gallery. Open the reading room for eight catalogue plates, print layout and suite manifest. See [completion plan](COMPLETION_PLAN.md). The next step is artist review of the visual direction, then independent historical review under the proposed [archive policy](ARCHIVE_POLICY.md) and exhibition planning under the [catalogue brief](CATALOGUE.md).
