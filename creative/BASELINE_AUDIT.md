# Baseline continuity audit (19 December 2026)
Reviewed the newly pushed docs/HOW_IT_WORKS.md and the current archived dataset and contact sheet. Scope is offline artifact consistency, not independent historical verification or deployment.

- Initial baseline commit c244a7425349a26f08238f6b04f6a7d321e84cba to creative v0.5 commit a4115ebd355c277c3b53e3ca2f3167070dba3362: only additions under creative/; no original file changed or deleted by our work.
- The owner's new push added docs/HOW_IT_WORKS.md and updated README.md and docs/REVIEW_BRIEF.md. No archived data or contact sheet changes in that push.
- incidents/verified.json contains 256 selected, 22 reserve. All 256 selected have unique, well-formed 32-byte fingerprints, year matching recorded date and a nonempty source field.
- art/contact-sheet.html contains 256 figures. All 256 matched selected record order, labels, abbreviated fingerprint footer and year in the original SVG. This confirms internal artifact consistency, not the correctness of a source's description.
- docs/HOW_IT_WORKS.md says 33 historical and 223 leaderboard entries. The actual selected records contain 34 with rektRank=0 and 222 with nonzero rank, matching INCIDENTS.md. Correct this count in the source documentation at the next editorial review; do not reorder the archive to match the prose.
- 176 selected records report a second explorer check (23 Blockstream, 149 Blockscout, 4 Routescan); 80 have RPC-only or unavailable explorer corroboration (73 no keyless API, 7 access denied). These are stored claims, not fresh network verification.
- Four selected records have numeric zero in the loss/amount field. Clarify whether truly zero or unknown; never interpret missing evidence as a low-impact event.
- docs/REVIEW_BRIEF.md still states that only 32 received owner sign-off and independent review had not occurred. HOW_IT_WORKS.md explains the mechanism, not new per-record independent review. If separate full-collection review exists, attach its per-record decisions and evidence, rather than treating a transaction-existence check as proof of the event attribution.
- The three historical pilot entries use the exact original archived fingerprints and exact first-edition contact sheet SVGs, but the specific event-to-transaction links await independent review; the published narratives have source corroboration.

No changes made to original financial or contract functionality. The upgrade is an offline artwork and historical presentation study.
