> **Applied 2026-12-21, by the owner's approval.** What was applied to `incidents/verified.json`: 46 labels tidied (style: month format, capitals); loss figures redefined as money actually taken, valued at the time, before any later return (corrected rows keep the old figure as `listedAmountM` and carry an `amountNote`); classes changed for rows 126, 165 and 247 (0-based index); and three rows replaced because they were not hacks or thefts. Chosen swaps: index 88 (Aave wstETH oracle cap misconfiguration) became **Sturdy Finance**, index 109 (Snowdog) became **Moby Trade**, index 249 (Uniswap V3 UNI-USDT misplaced liquidity) became **Tornado Cash Governance**. Midas Capital and Unibot, proposed below for those slots, were not used. Kept by the owner's rule/curation, not replaced: **King of the Ether Throne (index 14)** and **Fomo3D (index 23)**, so the two "Drop" rows for them below were not applied. The original list is frozen in `incidents/verified-v1.json` and the historical archive edition still describes it. The text below is the original proposal, left unchanged.

> Status line when this was written: proposed 2026-12-21, not applied.

# Postmortem archive: corrections review (256 rows, read-only)

Output: `corrections.json` (52 entries: 37 fix, 10 owner-call, 5 replace). Index is 0-based = verified.json `selected` position; narrative `original_row` = index+1. Every other row is a plain keep.

## What was checked
- **Chain, existence, date, year (my own lookups, 254 of 256).** Each hash was fetched from public RPC / mempool.space and found on the listed chain; the block's UTC date equals the listed date and the year equals the block year for all 254. So no "date off by a day" correction is justified: where sources say a day earlier or later (Transit Swap, Velocore, ResupplyFi, Onyx Nov 2023, Polter, NEAR Intents, Dego, DODO, Sonne...), the difference is time zone; the archive date is the transaction's UTC date. Remaining two: Munchables (found by listing block 1339479 on Blast RPC, dated 2024-03-26T21:32:53Z; the by-hash lookup returns nothing there) and TAC (explorer.tac.build API: success, block 24662148, 2026-08-22T19:46:37Z).
- Chain-stays rule: Gatecoin (BTC tx), Chainflip (BTC), THORChain May 2026 (Base), ApeCoin (ApeChain), Bunni, DeltaPrime Nov 2024 (Arbitrum; most loss on Avalanche), Orion, Dexible, New Market Trading, Initia, Steadefi, Bedrock, GemPad, bZx Nov 2021 (Ethereum follow-on tx) are all confirmed as transactions on the listed chain, so the chain is left unchanged. Labels/tiers are separate.
- **Mechanical (all 256):** tier equals bucket of amountM (<3,<10,<40,<150,else): 0 mismatches; year equals date year: 0; labels are 1-64 printable ASCII with no `" \ < > &`: 0 violations; hashes unique (no duplicate tx); no duplicate event under two labels (same-project pairs such as the two bZx Feb 2020, Value DeFi 5/7 May 2021, Aztec Connect 14 Jun / Aztec Bridge 17 Jun 2026 are separate incidents per sources). Style: month format is mixed (19 full month names vs ~38 three-letter), "Feb 18 2020" day format, "Deus Finance" vs "Deus DAO", unsuffixed first rows next to suffixed repeats. Fixes proposed in the file, tagged STYLE. Cosmetic: row 27 amountM is 0.35000000000000003.
- **Amount vs narrative summary:** parsed every dollar figure in summary + contested. Outliers (>25% or tier-changing): Unizen (21 vs 2.1), Lucky Star/FSL (2.79 is two projects), LuBian (14,847 vs 3,500 at the time), zero-amount rows (bZx 18 Feb 645K, PoWH ~800K, King of the Ether, Fomo3D prize), DODO (2.0 net vs 3.8 gross), plus nominal-vs-realised gaps (Gala, BNB Token Hub, BonqDAO, TAC, Audius, Shezmu, Poly 2023). The BTC-era rows (rows 0-13) cite no dollar figure in the summaries; not checked beyond the BTC counts.

## Replacements (all from `reserve`; hash exists, receipt/status 0x1 where I could get one, date matches, the rekt.news article contains the hash)
| Drop (index) | Reason | Proposed |
|---|---|---|
| 14 King of the Ether Throne | failed payments, refunded, no loss | Sturdy Finance (12 Jun 2023, Ethereum, ~$0.8M) |
| 23 Fomo3D round one | prize paid under the rules | Tornado Cash Governance (20 May 2023, Ethereum, ~$0.75M; hash is a step in the takeover, medium) |
| 88 Aave wstETH (Mar 2026) | configuration error, ~512 ETH to liquidators, reimbursed | Midas Capital (15 Jan 2023, Polygon, ~$0.66M) |
| 109 Snowdog | disputed buyback, not an exploit | Moby Trade (8 Jan 2025, Arbitrum, ~$1.0M) |
| 249 Uniswap UNI-USDT | user error | Unibot (31 Oct 2023, Ethereum, ~$0.64M) |
The reserve holds only 22 rows, all under $1.1M; none is a major event. No historically larger missing event has a verified single hash in the repo (see leaderboard_skipped.md); I did not source any outside the reserve.

## Judgement calls the file leaves to the owner
- Valuation rule: archive mixes headline/nominal and realised values. Largest gaps: BonqDAO $120M nominal vs ~$1.7M realised (tier 4 vs 1), Gala $216M vs ~$21.8M (5 vs 3), BNB Token Hub $586M vs ~$127M (5 vs 4), TAC $7.5M vs ~$0.95M (2 vs 1). Also Audius ($6M vs ~$1.1M), Shezmu ($4.9M vs ~$0.7M), Poly Network 2023 ($4.4M vs $10-20M): not in file as changes.
- Kept deliberately (listed discrepancy, no registry effect): returned/recovered events (Euler, Lendf.Me, KiloEx, HTX, Ronin 2024, GMX, Poly 2021), rug/insider rows classed Other, exchange hot-wallet rows classed Key Compromise by convention (Tether, CoinBene, Binance 2026, Duelbits), POTS and TesseraDAO (key vs insider unestablished), bZx Feb 2020 class Flash Loan, Wintermute OP tokens ($27.6M valuation of tokens controlled, ~1M OP sold), Compound Proposal 62 ($147M includes amounts at risk, not stolen), Harvest ($25M vs $33.8M loss text, same tier).

## Not checked / unresolved
- Transaction role: whether each hash is the exploit transaction was not re-read for the 250 rows I did not replace; I only confirmed existence, chain, UTC date and year. For 127 Ethereum/other rows the public node returned a null receipt, so execution status was re-confirmed only for 104 EVM rows (0x1); the other status checks rest on the earlier ledger.
- Several cited pages refused fetches (The Block, blastscan, some Medium posts); amounts that rest only on those are as quoted in the narratives.
- Gatecoin ETH-side hash, bZx Nov 2021 Polygon/BSC hash, Lucky Star vs FSL owner of the hash, Eminence class, Poly 2023 realised loss, Levyathan real loss: unresolved.
- Dates of King of the Ether, PoWH (exact day) not independently stated by sources.
- Class assignments overall are editorial; I changed only where a source contradicts the class (Lighter, Summer Finance) and left others.
