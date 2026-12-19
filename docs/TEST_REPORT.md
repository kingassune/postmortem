# Test report (milestone 3, 256 incidents x 8 editions)

Run on 2026-12-19 with Foundry 1.8.4, solc 0.8.24, optimizer 200 runs, against the real dataset
(`src/IncidentData.sol`, generated from `incidents/verified.json`).

```
forge test --threads 2                       # 41 tests, all pass; the 8 tokenURI sweeps take about 6 minutes
forge test --gas-report --match-contract "MintTest|RegistryTest"
forge coverage --no-match-coverage "(test|script)/" --no-match-test "test_tokenURIs_"
```

## Result

41 tests in 3 suites, 0 failed. Fuzz tests ran 256 cases each.

| Work order item | Test |
|---|---|
| Supply cap (2,048) | `test_supplyCap`, `test_lastTokenCannotBeOversold` |
| Per-wallet cap | `test_perWalletCap` |
| Price | `test_priceEnforcedExactly` |
| Reserve mint | `test_reserveMintedToOwnerAtDeploy`, `test_reserveUpToMaxAndNone`, `test_constructorRejectsBadReserve`, `test_mintSkipsReservedIds` |
| Withdraw access | `test_withdraw`, `test_withdrawFailureReverts` |
| `tokenURI` for every id is valid JSON and well-formed SVG | `test_tokenURIs_0000_0255` ... `test_tokenURIs_1792_2047` (all 2,048 ids) |
| Determinism | `test_deterministic`, `test_editionsShareFractureAndDifferInGlyphs` (all 256 incidents) |
| After `lock()` every setter reverts | `test_afterLockEverySetterReverts`, `test_afterLockSeedAndLockRevert` |
| Royalty 5% to owner | `test_royaltyIsFivePercentToOwner`, `testFuzz_royalty` |
| Fuzz mint quantities and callers | `testFuzz_mint` |
| Bitcoin ids shown without `0x` | `test_footerPrefixBitcoinVsEvm` (all 256 incidents) |
| Gas report and `eth_call` size check | below |

The well-formedness check is a tag-balance parser written in the test, not a full XML
parser. A strict parser is run over live `tokenURI` output in milestone 4.

## Coverage

Measured without the eight `tokenURI` sweeps, which only repeat paths other tests already reach.

| File | Lines | Statements | Branches | Functions |
|---|---|---|---|---|
| src/IncidentData.sol | 99.65% (281/282) | 99.65% (288/289) | 100% (8/8) | 100% (9/9) |
| src/IncidentRegistry.sol | 100% (32/32) | 100% (62/62) | 100% (8/8) | 100% (6/6) |
| src/Postmortem.sol | 100% (77/77) | 99.15% (116/117) | 97.06% (33/34) | 100% (12/12) |
| src/Renderer.sol | 100% (89/89) | 100% (131/131) | 100% (35/35) | 100% (12/12) |
| Total | 99.79% (479/480) | 99.67% (597/599) | 98.82% (84/85) | 100% (39/39) |

The one uncovered line in `IncidentData.sol` is the guard for an out-of-range batch number.

## Gas

| Call | Min | Median | Max |
|---|---|---|---|
| `Postmortem.mint` | 23,674 (revert) | 131,090 | 150,472 |
| `Postmortem.lock` | | 53,926 | |
| `Postmortem.setRenderer` | | 49,328 | |
| `Postmortem.withdraw` | | 27,025 | 30,529 |
| `IncidentRegistry.seed` (one batch of 32; 8 batches in all) | | 3,414,402 | 3,607,308 |
| `IncidentRegistry.lock` | | 48,598 | |

Seeding all 256 records costs about 27.5M gas across the 8 transactions.

## `tokenURI` as an `eth_call`

Measured over all 2,048 ids:

| Measure | Value | Limit asserted in the test |
|---|---|---|
| Largest SVG | 9,380 bytes | under 12,000 |
| Largest `tokenURI` response | 17,377 bytes | under 24,000 |
| Highest gas for one `tokenURI` call | 6,016,119 | under 10,000,000 |

## Mutation check

Done on the 32-incident version of the suite: changing `MAX_PER_WALLET` from 2 to 3 made
`test_perWalletCap` fail, as it should. The change was reverted. Not repeated after the resize.
