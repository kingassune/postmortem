# POSTMORTEM — historical edition independent review handoff

## Freeze and scope
The original 256 records and the original contact-sheet SVGs are retained. The original reference is the repository's full 32-byte transaction hash, displayed as a 0x-prefixed archival reference. The full reference is engraved on every proposed upgraded plate and stored in the SVG description and metadata. A hash is a reference, not proof of what happened or of the role that transaction played. Original contact sheet blob: 4f538fc8734bfd7c9adbf1acb4a67f7968ae7639.

The upgraded edition is an offline art and research exhibition, not a deployment. The historical Monolith geometry and original archive fingerprints are carried forward; the new edition has an engraved margin and distinct edition IDs. Prior synthetic studies and the three historical pilot plates remain intact. The eight readings are artistic chapters, not actual stages of attacks.

## Reproduce the proposed edition
From the repository root: `node creative/build-archive.cjs creative/generated`
The output contains archive.html, archive-renderer.js, archive-data.json and archive-review.json. Open via a local static server. The read-only gallery uses the original SVG bytes, 2,048 proposed plates, per-record full reference, provenance JSON, and transcripts. Browser read-aloud uses the device's available voice; transcripts are the durable authored record. No web services are required to generate the art.

## Independent review checklist
1. Re-run build; compare all original SVG SHA-256 and all 2,048 art-body and plate SHA-256 values. Confirm full reference matches original archive row and visible engraving.
2. For every row, independently confirm event identity, network, date, reference existence and reference's actual historical relationship. Document discrepancies and confidence. Keep unresolved rows visible as pending rather than changing the preserved original.
3. Verify historical accounts against reliable sources, preferably primary records and independent corroboration. Describe effects, consequences, accountability and lessons without operational attack instructions. Distinguish confirmed events from interpretations; check contested names/dates and source rights. Record citations and editorial approval in review ledger.
4. Review visual coherence, legibility of engravings at intended print sizes, SVG reproducibility, file rights, accessibility, and originality. Ask artist to approve the proposed edition; review all 256 families, not only curated examples.
5. Oral history: develop an individual, source-backed account of each confirmed event, followed by clearly labelled artistic reflection (the eight readings). Maintain a concise transcript, source list, reviewer and revision history. Preserve corrections instead of replacing evidence silently.
6. Confirm that every plate's provenance record associates with its original and that narration never asserts unsupported claims. Reviewers should return an immutable snapshot of the proposed edition, a finding ledger, and a written disposition per record (approved / correction required / unresolved).

Three prior event descriptions have been source-checked, but exact transaction relationships remain pending across all 256. The remaining 253 contain original archive labels, dates and network names only, with explicitly interpretive oral passages. No independent review is claimed. This handoff is ready for verification, not for declaring the archive historically final.

## Preservation principles
Keep the artwork, complete archive reference, historical citations, transcript, renderer version, original and upgraded digests, correction log, and review disposition portable and self-contained. Preserve the original edition and each subsequent reviewed edition separately. Historical authority comes from evidence and independent review, not merely the permanence of storage.
