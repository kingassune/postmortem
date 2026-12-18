# Test report (milestone 3)

Run on 2026-12-18 with Foundry 1.8.4, solc 0.8.24, optimizer 200 runs.

```
forge test                                   # 33 tests, all pass
forge test --gas-report --no-match-contract MetadataTest
forge coverage --no-match-coverage "(test|script)/"
```

## Result

33 tests in 3 suites, 0 failed. Fuzz tests ran 256 cases each.

| Work order item | Test |
|---|---|
| Supply cap | `test_supplyCap`, `test_lastTokenCannotBeOversold` |
| Per-wallet cap | `test_perWalletCap` |
| Price | `test_priceEnforcedExactly` |
| Reserve mint | `test_reserveMintedToOwnerAtDeploy`, `test_constructorRejectsBadReserve`, `test_mintSkipsReservedIds` |
| Withdraw access | `test_withdraw`, `test_withdrawFailureReverts` |
| `tokenURI` for all 256 ids is valid JSON and well-formed SVG | `test_all256TokenURIs` |
| Determinism | `test_deterministic`, `test_editionsShareFractureAndDifferInGlyphs` |
| After `lock()` every setter reverts | `test_afterLockEverySetterReverts`, `test_afterLockSeedAndLockRevert` |
| Royalty 5% to owner | `test_royaltyIsFivePercentToOwner`, `testFuzz_royalty` |
| Fuzz mint quantities and callers | `testFuzz_mint` |
| Gas report and `eth_call` size check | below |

The well-formedness check is a tag-balance parser written in the test, not a full XML
parser. A strict parser is run over live `tokenURI` output in milestone 4.

## Coverage

| File | Lines | Statements | Branches | Functions |
|---|---|---|---|---|
| src/IncidentData.sol | 100% (34/34) | 100% (33/33) | n/a | 100% (1/1) |
| src/IncidentRegistry.sol | 100% (32/32) | 100% (62/62) | 100% (8/8) | 100% (6/6) |
| src/Postmortem.sol | 100% (63/63) | 98.89% (89/90) | 95.24% (20/21) | 100% (12/12) |
| src/Renderer.sol | 100% (89/89) | 100% (131/131) | 100% (35/35) | 100% (12/12) |
| Total | 100% (218/218) | 99.68% (315/316) | 98.44% (63/64) | 100% (31/31) |

## Gas

| Call | Min | Median | Max |
|---|---|---|---|
| `Postmortem.mint` | 23,608 (revert) | 125,192 | 150,406 |
| `Postmortem.lock` | | 53,948 | |
| `Postmortem.setRenderer` | | 49,328 | |
| `Postmortem.withdraw` | | 27,025 | 30,529 |
| `IncidentRegistry.seed` (all 32 in one call) | | 3,516,810 | |
| `IncidentRegistry.lock` | | 48,598 | |

## `tokenURI` as an `eth_call`

Measured over all 256 ids with the signed-off dataset:

| Measure | Value | Limit asserted in the test |
|---|---|---|
| Largest SVG | 9,380 bytes | under 12,000 |
| Largest `tokenURI` response | 17,377 bytes | under 24,000 |
| Highest gas for one `tokenURI` call | 5,083,411 | under 10,000,000 |

## Mutation check

Changing `MAX_PER_WALLET` from 2 to 3 made `test_perWalletCap` fail, as it should. The change was reverted.
