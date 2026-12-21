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

## v0.4 — Monolith
- Fifth visual language, extending Strata into fractured monumental planes with deterministic etching, family-specific silhouettes and four tonal palettes.
- Six artist-review study plates selected from twelve visually inspected candidates. Export the six-plate sequence (SVG) or individual conservation digests (JSON).
- 256 × 8 × 5 = 10,240 experimental compositions. Earlier four visual languages retained with their original work IDs and exact SVG bytes.
- Atlas schedules thumbnail rendering in small batches to reduce UI stalls. Desktop studio/selection/catalogue interactions were sampled; the post-batching desktop Atlas toggle worked both ways and visible tiles rendered. Full mobile and print QA still open.
- Synthetic studies only. No historical attribution or physical production.

## v0.5 — What the fracture leaves behind
- Twelve proposed exhibition works selected after visually reviewing 48 Monolith candidates; arranged in three thematic rooms: Structure, Interruption and Persistence.
- Independent artwork review choices (keep, revisit, exclude); saved in browser-local storage where available, reversible, never delete or modify artwork.
- Exhibition SVG export includes all 12 study plates; review JSON includes choices and original SVG SHA-256 digests. A proposed unreviewed selection is preserved in EXHIBITION_EDIT.json.
- Desktop preview verified selection and persistence after reload, then cleared test choices. Mobile and physical print verification remain open.
- All rendering code and original study identities are preserved. No historical verification, final artist approval or institutional endorsement is claimed.

## v0.6 — Historical continuity pilot
- Three original archive records with source-checked historical summaries and why they matter, side-by-side exact original contact-sheet SVGs and archive-fingerprint-derived Monolith studies.
- Eight new readings per record, 24 proposed historical studies with separate IDs and conservation records. The original fingerprint determines rotation and fault path; artistic choices remain explicit.
- Prior 10,240 synthetic compositions are preserved; original archive and renderer untouched. Exact transaction linkage and independent reviewer/artist sign-off remain pending. Await newer full historical-review branch/report before scaling to all 256.

## Experimental forensic and cultural studies
- Four forensic directions across three archive pilot records (12 studies): Black Ledger, Signal / Silence, Cold Evidence and Afterimage.
- Three cultural directions across the same records (9 studies): Channel Memory, Underground Press and ANSI Relic. Historical source notes and clearly labeled interpretive art are separate from the original historical evidence.
- Each new plate preserves the full archival transaction reference and original SVG provenance; previous artwork, original data and review records remain intact. No personal handles or private recollections are included in the repository. No final style has been approved.
