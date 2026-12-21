# POSTMORTEM — forensic identity and cultural memory

## Scope
These creative proposals restore the digital-forensic identity of the original work while retaining the more considered composition of the Monolith edition. They are supplemental offline artwork and exhibition studies, not changes to the historical archive or its independently reviewed narratives. The three historical pilot records provide a controlled comparison, not a claim that the cultural precedents caused or are connected to any specific incident.

## Visual vocabulary
| Direction | Approach |
| --- | --- |
| Black Ledger | Dark architectural slabs, restrained etching, copper seam. |
| Signal / Silence | Hash-derived marks, gaps in the register, restrained phosphor palette. |
| Cold Evidence | Blue technical linework, grid, registration marks. |
| Afterimage | Crimson and bone fragments, echoes and displacement. |
| Channel Memory | Abstract IRC-inspired glyphs; no real transcript or invented testimony. |
| Underground Press | Original halftone print textures and editorial structure; no borrowed magazine artwork. |
| ANSI Relic | Encoded character cells inspired by the text-mode art tradition. |

The original transaction reference stays visible on each plate and is embedded as metadata. The fracture is derived from the archived reference. Palette, marks, and textures are artistic choices, not attack evidence. The initial recommendation is to compare Black Ledger and Signal / Silence, with Channel Memory and ANSI Relic informing a more distinctive visual grammar. Artist preference has not been established.

## Research and exhibition context
- [NYC2600 — About 2600](https://nyc2600.net/about/about-2600/): the periodical, meetings, and community knowledge exchange; founded in 1984.
- [History of IRC — Daniel Stenberg](https://daniel.haxx.se/irchistory.html): IRC's emergence from a bulletin board project in Finland in 1988.
- [Hack-Tic magazine archive index](https://www.hacktic.nl/): surviving issues from the Dutch hacker publishing culture, 1989–1994.
- [Michael Hargadon, Concordia University, *Like City Lights, Receding: ANSi Artwork and the Digital Underground, 1985–2000*](https://spectrum.library.concordia.ca/id/eprint/7341/): research on character-cell art and its social context.
- [New Museum / Rhizome — First Look: The Thing BBS](https://www.newmuseum.org/exhibition/first-look-the-thing-bbs/): museum presentation of an early online art community and its archive.
- [Electronic Frontier Foundation — Appeals Court Overturns Andrew Auernheimer Conviction, Library of Congress web archive](https://webarchive-beta.loc.gov/playback-services/general/20240224010919mp_/https%3A/www.eff.org/press/releases/appeals-court-overturns-andrew-weev-auernheimer-conviction): the 2014 venue ruling is a legal-history reference, not proof of innocence or endorsement.
- [Data & Society — Media Manipulation and Disinformation Online](https://media.glaad.org/wp-content/uploads/2021/05/20104946/DataAndSociety_MediaManipulationAndDisinformationOnline-1.pdf): context for Auernheimer's documented later white-supremacist activity and online harm. Do not reproduce extremist messages or celebrate individuals.

## Proposed exhibition structure
1. **The Underground** — the communities, pseudonymity, creative constraints, and independent publishing that preceded contemporary blockchain culture.
2. **The Fracture** — documented security incidents and human effects. Present source-backed accounts, not operational reconstructions.
3. **The Memory** — what survives: a reference, a visual scar, a source, a correction, and a transcript.

Proposed statement: Before there was a ledger, there was a channel. Before permanent records, there were conversations, aliases and memories. POSTMORTEM examines what survives when digital systems fail and the communities around them change.

Oral history should separate corroborated facts, personal recollections, and artistic interpretations. Capture only the artist's consented materials. Do not identify private people, publish personal aliases or attribute activity to them without consent and reliable evidence. The private autobiographical conversation is not included in this repository. Technical skill is not moral authority. Document the effects of harms and the importance of repair and accountability, not glorification or operational detail.

## Reproduction
From the repository root, build the offline archive with `node creative/build-archive.cjs creative/generated`. Serve the generated directory locally to inspect `directions.html` and `culture.html`. Run `node creative/test-cultural-studies.cjs creative/generated` for the 21-pilot-art validation. The existing renderer, artwork, original source bytes and historical review ledger are not modified. Keep the new studies explicitly provisional until artist selection and exhibition review.
