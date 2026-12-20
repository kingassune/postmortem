# Test report (milestone 3, 256 incidents x 8 editions)

Run on 2026-12-20 with Foundry 1.8.4, solc 0.8.24, optimizer 200 runs, against the real dataset
(`src/IncidentData.sol`, generated from `incidents/verified.json`) and the "Raw + glitch" renderer.

```
node tools/gen_art_vectors.js                # reference art -> test/vectors/art-digests.json (2,048 digests)
forge test --threads 2                       # 44 tests, all pass; about 21 minutes, nearly all in the 9 full sweeps
forge test --gas-report --match-contract "MintTest|RegistryTest"
forge coverage --no-match-coverage "(test|script)/" --no-match-test "test_tokenURIs_|test_artMatchesReference"
```

## Result

44 tests in 3 suites (17 mint, 8 registry, 19 metadata), 0 failed. Fuzz tests ran 256 cases each.

| Work order item | Test |
|---|---|
| Supply cap (2,048) | `test_supplyCap`, `test_lastTokenCannotBeOversold` |
| Per-wallet cap | `test_perWalletCap` |
| Price | `test_priceEnforcedExactly` |
| Reserve mint | `test_reserveMintedToOwnerAtDeploy`, `test_reserveUpToMaxAndNone`, `test_constructorRejectsBadReserve`, `test_mintSkipsReservedIds` |
| Withdraw access | `test_withdraw`, `test_withdrawFailureReverts` |
| The contract draws exactly what the reference draws | `test_artMatchesReference_all2048`: 2,048 of 2,048 byte-identical |
| `tokenURI` for every id is valid JSON and well-formed SVG, and its image is the reference artwork | `test_tokenURIs_0000_0255` ... `test_tokenURIs_1792_2047` (all 2,048 ids) |
| Image is self-contained (no script, no `<image>`, no outside URL, font or link) | same sweeps, and `testFuzz_renderAnyRecordIsWellFormed` |
| Class, tier and label do not change the image | `testFuzz_artIgnoresClassTierAndLabel` |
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

`art/reference/rawglitch.js` is the specification of the artwork. `tools/gen_art_vectors.js`
runs it for every token id and writes the SHA-256 of each SVG to `test/vectors/art-digests.json`.
The suite renders every id through the registry and `src/Renderer.sol` and compares.

| Check | Result |
|---|---|
| Tokens whose SVG is byte-for-byte the reference's | 2,048 of 2,048 |
| Same comparison on the image decoded from `tokenURI` | 2,048 of 2,048 |
| Direct file comparison of all 2,048 SVGs during development (`cmp`) | 2,048 identical |

Limits of this check: it covers the 256 real hashes, not every possible hash. The under-12,000-byte
limit is exhaustive for the 2,048 real tokens (largest 9,797). For arbitrary hashes it is checked on
256 fuzz cases per run; the reference gave at most 10,049 bytes over 320,000 random renders, and
the renderer's buffer (20,000 bytes) is above the largest output the rules can produce.

## Coverage

Measured without the nine full sweeps (the eight `tokenURI` sweeps and the reference comparison),
which only repeat paths other tests already reach.

| File | Lines | Statements | Branches | Functions |
|---|---|---|---|---|
| src/IncidentData.sol | 99.65% (281/282) | 99.65% (288/289) | 100% (8/8) | 100% (9/9) |
| src/IncidentRegistry.sol | 100% (32/32) | 100% (62/62) | 100% (8/8) | 100% (6/6) |
| src/Postmortem.sol | 100% (89/89) | 99.25% (133/134) | 97.56% (40/41) | 100% (14/14) |
| src/Renderer.sol | 100% (398/398) | 99.24% (524/528) | 95.60% (87/91) | 100% (22/22) |
| Total of the four deployed files | 99.88% (800/801) | 99.41% (1007/1013) | 96.62% (143/148) | 100% (51/51) |

`src/legacy/RendererV1.sol` (the first artwork, kept for the record, not deployed) has no tests
any more and is left out of the total; with it the tool reports 89.89% of lines.
The one uncovered line in `IncidentData.sol` is the guard for an out-of-range batch number.

## Gas

| Call | Min | Median | Max |
|---|---|---|---|
| `Postmortem.mint` | 23,652 (revert) | 131,068 | 150,450 |
| `Postmortem.lock` | | 53,926 | |
| `Postmortem.setRenderer` | | 49,306 | |
| `Postmortem.withdraw` | | 27,003 | 30,507 |
| `IncidentRegistry.seed` (one batch of 32; 8 batches in all) | | 3,414,402 | 3,607,308 |
| `IncidentRegistry.lock` | | 48,598 | |

Seeding all 256 records costs about 27.5M gas across the 8 transactions.

## Contract sizes

| Contract | Runtime bytes | Limit 24,576 |
|---|---|---|
| `Renderer` | 13,346 | 11,230 to spare |
| `Postmortem` | 10,682 | 13,894 to spare |
| `IncidentRegistry` | 3,200 | 21,376 to spare |
| `RendererV1` (legacy, not deployed) | 7,120 | |

## `render` and `tokenURI` as an `eth_call`

Measured over all 2,048 ids. Gas is measured from a fresh call frame, as a node runs an
`eth_call` (`test_artMatchesReference_all2048`).

| Measure | Median | Max | Limit asserted in the test |
|---|---|---|---|
| `Renderer.render` gas | 1,524,803 | 2,226,977 | under 15,000,000 |
| `Postmortem.tokenURI` gas | 2,976,296 | 4,227,755 | under 15,000,000 |
| SVG size | | 9,797 bytes | under 12,000 |
| `tokenURI` response size | | 18,157 bytes | under 24,000 |

The eight `test_tokenURIs_*` sweeps also time `tokenURI` inside their own loop, where the
test's growing memory is charged to the call. That harsher figure peaks at 7,560,825 and is
asserted under 10,000,000.

## Mutation check

Done on the 32-incident version of the suite: changing `MAX_PER_WALLET` from 2 to 3 made
`test_perWalletCap` fail, as it should. The change was reverted. Not repeated after the resize.
