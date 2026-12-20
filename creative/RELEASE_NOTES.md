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
