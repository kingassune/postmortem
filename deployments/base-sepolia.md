# Base Sepolia deployment (test network, chain 84532)

Deployed 2026-12-20 with `script/Deploy.s.sol` from the project throwaway wallet.
Test values only: the price and reserve ids are not the mainnet decisions.

| Contract | Address | Source |
|---|---|---|
| IncidentRegistry | `0x07cc6C9678D4558989fb4EaE97f5312F4aF6893F` | verified on Blockscout |
| Renderer | `0x1d3d86Af4BfF849Cda7021a3E2a9b05B9570F892` | verified on Blockscout |
| Postmortem (token) | `0xABD219DF2e242B69F559b36456D69383202BBdF0` | verified on Sourcify (exact match) |

- Owner and deployer: `0x5c15863e64eb209656f7c9d416B8FA6eF7FEB419` (throwaway, testnet only)
- Name / symbol: POSTMORTEM / PMRT
- Price: 0.00001 test ETH. Reserve ids: 0, 8, 16.
- Registry locked and token locked in the deploy run.
- Test mint of two tokens: tx `0x522a2a9b7358f4ce59a8ec058988db86ed2cd442bd5960e3edecae6503617472`

Explorer: https://base-sepolia.blockscout.com/address/0xABD219DF2e242B69F559b36456D69383202BBdF0

Blockscout rate-limited the token verification request on the day, so it went
through Sourcify instead (`forge verify-contract <token> src/Postmortem.sol:Postmortem --verifier sourcify --chain 84532`).
