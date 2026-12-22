# Test report (Raw + glitch II, 256 incidents x 8 editions)

Run on 2026-12-21 with Foundry 1.8.4, solc 0.8.24, optimizer 200 runs, against the real dataset
(`src/IncidentData.sol`, generated from `incidents/verified.json`) and the "Raw + glitch II" renderer (final dataset).

```
node tools/gen_art_vectors.js                # reference art -> test/vectors/art-digests.json (2,048 digests)
forge test --threads 2                       # 60 tests, all pass; about 31 minutes on 2 cores, nearly all in the full sweeps
forge test --gas-report --match-contract "MintTest|RegistryTest"
forge coverage --no-match-coverage "(test|script)/" --no-match-test "test_tokenURIs_|test_artMatchesReference"
```

## Result

60 tests in 3 suites (27 mint, 8 registry, 25 metadata), 0 failed. Fuzz tests ran 256 cases each.

| Work order item | Test |
|---|---|
| Supply cap (2,048) | `test_supplyCap`, `test_lastTokenCannotBeOversold` |
| Per-wallet cap | `test_perWalletCap` |
| Price | `test_priceEnforcedExactly` |
| Reserve mint | `test_reserveMintedToOwnerAtDeploy`, `test_reserveUpToMaxAndNone`, `test_constructorRejectsBadReserve`, `test_mintFollowsThePublicOrderAndSkipsReserved` |
| Reserve + mint order hand out all 2,048 ids exactly once (ordinary, largest, first-positions, last-positions reserves and none) | `test_reservePlusOrderAssignsEveryIdExactlyOnce` |
| Mint order is a bijection, out-of-range reverts, spreads incidents, `nextIds` matches the mint | `test_idAtIsABijectionOver2048`, `test_idAtOutOfRangeReverts`, `test_idAtSpreadsIncidents`, `test_nextIdsReflectsStateAndSupply` |
| Name and symbol rule; lock refuses a bad renderer | `test_constructorRejectsBadNameOrSymbol`, `test_lockNeedsARealRenderer` |
| Two-step ownership, changeable after lock; cap counts addresses only | `test_ownershipIsTwoStepAndStaysChangeableAfterLock`, `test_walletCapDoesNotStopManyWallets` |
| `contractURI` and the new token name and description | `test_contractURI`, `test_tokenURINameAndDescription`, the sweeps |
| Withdraw access | `test_withdraw`, `test_withdrawFailureReverts` |
| The contract draws exactly what the reference draws | `test_artMatchesReference_all2048`: 2,048 of 2,048 byte-identical |
| `tokenURI` for every id is valid JSON and well-formed SVG, and its image is the reference artwork | `test_tokenURIs_0000_0255` ... `test_tokenURIs_1792_2047` (all 2,048 ids) |
| Image is self-contained (no script, no `<image>`, no outside URL, font or link) | same sweeps, and `testFuzz_renderAnyRecordIsWellFormed` |
| Class and tier change the image (all 256 records, all editions); chain id only changes the `0x` prefix; out-of-range records and oversize labels revert | `test_classAndTierChangeTheArt`, `testFuzz_chainIdOnlyChangesTheHashPrefix`, `test_rendererRejectsRecordsOutsideItsRanges`, `test_overflowRevertsInsteadOfCorrupting` |
| Every class x tier x edition is well-formed and self-contained | `test_everyClassTierEditionIsWellFormed`, `testFuzz_renderAnyRecordIsWellFormed` |
| Reading attribute and the word printed in the art | `test_readingNames`, the sweeps |
| Determinism | `test_deterministic`, `test_editionsShareFractureAndDiffer` (all 256 incidents, all 8 editions) |
| After `lock()` every setter reverts | `test_afterLockEverySetterReverts`, `test_afterLockSeedAndLockRevert` |
| Royalty 5% to owner | `test_royaltyIsFivePercentToOwner`, `testFuzz_royalty` |
| Fuzz mint quantities and callers | `testFuzz_mint` |
| Bitcoin ids shown without `0x` | `test_footerPrefixBitcoinVsEvm` (all 256 incidents) |
| Gas report and `eth_call` size check | below |

The well-formedness check is a tag-balance parser written in the test, not a full XML
parser. A strict parser is run over live `tokenURI` output in milestone 4.

## The art matches its reference

`art/reference/rawglitch2.js` is the specification of the artwork. `tools/gen_art_vectors.js`
runs it for every token id and writes the SHA-256 of each SVG to `test/vectors/art-digests.json`.
The suite renders every id through the registry and `src/Renderer.sol` and compares.

| Check | Result |
|---|---|
| Tokens whose SVG is byte-for-byte the reference's | 2,048 of 2,048 |
| Same comparison on the image decoded from `tokenURI` | 2,048 of 2,048 |
| Direct file comparison of all 2,048 SVGs during development (`cmp`) | 2,048 identical |

Limits of this check: the 2,048 digests cover the 256 real hashes, not every possible hash. During
development the renderer was also compared with the reference on 1,960 further inputs (random
hashes; every class x tier x edition three times; years 2009-2100; chain ids 0, 1, 56, 8453):
all identical (a one-off check, the vectors file is not kept). The size limit (16,000 bytes) is
exhaustive for the 2,048 real tokens (largest 12,206) and fuzzed for arbitrary hashes; the
reference gave at most 14,681 bytes over 150,000 random tier-5 renders. The renderer's buffer is
20,000 bytes and every write is bounds-checked, so an oversize plate reverts and cannot corrupt
memory.

## Coverage

Not re-measured for this version. The figures of the previous version no longer apply.

## Gas

Measured on Base Sepolia 2026-12-21: whole deployment 36,943,335 gas in 14 transactions; first mint of two 133,235 gas.
Other calls are not re-measured except `render` and `tokenURI` below. `Postmortem.lock` now also
renders incident 0 once (about 0.7M gas), and `mint` computes its ids through the permutation.

## Contract sizes

| Contract | Runtime bytes | Limit 24,576 |
|---|---|---|
| `Renderer` | 22,763 | 1,813 to spare |
| `Postmortem` | 13,270 | 11,306 to spare |
| `IncidentRegistry` | 3,200 | 21,376 to spare |
| `RendererV1`, `RendererV2` (legacy, not deployed) | 7,120; 13,346 | |

The renderer fits only because its arithmetic is unchecked (see the note in `src/Renderer.sol`).

## `render` and `tokenURI` as an `eth_call`

Measured over all 2,048 ids. Gas is measured from a fresh call frame, as a node runs an
`eth_call` (`test_artMatchesReference_all2048`).

| Measure | Median | Max | Limit asserted in the test |
|---|---|---|---|
| `Renderer.render` gas | 718,219 | 1,374,168 | under 15,000,000 |
| `Postmortem.tokenURI` gas | 2,367,520 | 3,874,368 | under 15,000,000 |
| SVG size | | 12,206 bytes | under 16,000 |
| `tokenURI` response size | | 22,557 bytes | under 24,000 |

The eight `test_tokenURIs_*` sweeps also time `tokenURI` inside their own loop, where the
test's growing memory is charged to the call. That harsher figure peaks at 9,950,347 and is
asserted under 16,000,000 (geth's default `eth_call` cap is 50,000,000).

## Mutation check

Done on the 32-incident version of the suite: changing `MAX_PER_WALLET` from 2 to 3 made
`test_perWalletCap` fail, as it should. The change was reverted. Not repeated after the resize.
