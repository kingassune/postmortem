# Base Sepolia deployment (test network, chain 84532)

## Current: Raw + glitch II, corrected incident list (deployed 2026-12-21)

Deployed with `script/Deploy.s.sol` from the project throwaway wallet at commit 93f58de.
Test values only: the price and reserve ids are not the mainnet decisions.

| Contract | Address | Source |
|---|---|---|
| IncidentRegistry | `0x72b795906A32400C8DeBdE7Ed7d638054D34e236` | verified on Sourcify (match) |
| Renderer | `0x9E749624a416afC3512BaA75509dbA5169DCC126` | verified on Sourcify (match) |
| Postmortem (token) | `0x8A220C773F29A499A43fDaDC3e8B00e7fB7C884C` | verified on Sourcify (match) |

- Owner and deployer: `0x5c15863e64eb209656f7c9d416B8FA6eF7FEB419` (throwaway, testnet only)
- Name / symbol: POSTMORTEM / PMRT. Price: 0.00001 test ETH. Reserve ids: 0, 8, 16.
- Registry locked and token locked in the deploy run. Test mint of ids 1199 and 1403, the two `nextIds` announced:
  tx `0x57d0265eb04212607d1e925e58eae87f8888cd1c729aa47a160874f88f4e5448`

Explorer: https://base-sepolia.blockscout.com/address/0x8A220C773F29A499A43fDaDC3e8B00e7fB7C884C

---

## Superseded: Raw + glitch, first version (deployed 2026-12-20)

Deployed with `script/Deploy.s.sol` from the project throwaway wallet at commit c8f71ab.
Test values only: the price and reserve ids are not the mainnet decisions.

| Contract | Address | Source |
|---|---|---|
| IncidentRegistry | `0xaa7E88E8aB8c9c7CF2f00947fCb357429b296cad` | verified on Sourcify (exact match) |
| Renderer | `0x84715a3011922Da126134191397Cd0e3875Cfb67` | verified on Sourcify (exact match) |
| Postmortem (token) | `0xe1f87A01B634e1bDE3ed67C6d3025C252Ee9fD85` | verified on Sourcify (exact match) |

- Owner and deployer: `0x5c15863e64eb209656f7c9d416B8FA6eF7FEB419` (throwaway, testnet only)
- Name / symbol: POSTMORTEM / PMRT. Price: 0.00001 test ETH. Reserve ids: 0, 8, 16.
- Registry locked and token locked in the deploy run. Two tokens minted as a test (ids 1, 2).

Explorer: https://base-sepolia.blockscout.com/address/0xe1f87A01B634e1bDE3ed67C6d3025C252Ee9fD85

---

## Superseded: first artwork (same day, earlier)

The deployment below carries the first renderer. It is locked and cannot be changed; it is kept here as a record.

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
