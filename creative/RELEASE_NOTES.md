# Creative laboratory v0.2 — Exhibition and conservation layer
- Six experimental selected works, each linking to the matching family, interpretation and visual language.
- Compare three treatments of a single composition.
- Atlas wall elevation mode and direct family lookup.
- Export a conservation JSON record for each synthetic study, including source label, renderer version, work ID, full fingerprint and SHA-256 of the canonical SVG where supported.
- Renderer v0.1 remains unchanged; no real incident mappings or final artist approvals are implied.
- Improved label sizes and gallery navigation.
- Run `node creative/test-renderer.cjs` for the 6,144-composition XML, uniqueness and determinism sweep.
- Run `node creative/test-exhibition-model.cjs` from repository root for a lightweight, mocked-DOM check of selection, lookup, comparison, installation toggle and independent SHA-256 verification. This is not browser QA.
- Real historical archive review, physical material testing, and final artist selection remain open.

## v0.3 — Strata and the reading room
- Fourth visual language, Strata: a distinct architectural rendering system with elongated layered marks and fracture geometry, not a palette swap. All prior renderer compositions remain unchanged.
- New default view showcases Strata; three additional curated synthetic plates.
- 256 × 8 × 4 = 8,192 possible experimental compositions, not a final edition.
- Eight-plate catalogue, print stylesheet, SHA-256 suite manifest, installation dimensions and review status.
- Atlas loads images as they enter the viewport in supporting browsers to reduce initial and update rendering work.
- No actual incident linkage, physical production, or independent review is claimed.
