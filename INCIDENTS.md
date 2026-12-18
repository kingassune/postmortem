# INCIDENTS

Candidate dataset for the registry. **40 candidates** (owner picks 32) and 17 in reserve.
Nothing here is seeded on-chain until the owner signs this list off.

## How each hash was confirmed

1. The hash was copied from a published write-up fetched during research, never recalled.
2. `tools/build_incidents.py` then re-checked every record independently: the transaction exists on the stated chain through a public RPC node, its receipt shows success, and its block date equals the date in the table.
3. The same script looked the hash up through a block explorer API (Blockscout or Routescan) and compared the block number. The result is in the per-record notes below.

Limits the owner should know before signing:

- The explorer links in the table point at Etherscan-family explorers, which block automated readers. They were not opened by the agent; step 3 used other explorers' APIs. Clicking each link once is the remaining human check.
- The postmortem pages were read through a fetch tool that summarises pages, so a hash was usually taken from a link target. On-chain date, sender and target agree with each write-up, but the pages were not compared byte for byte.
- Step 3 succeeded for 43 of the 57 records. The other 14 rest on step 2 alone: 11 are on BNB Chain, Polygon or Arbitrum, where no keyless explorer API was reachable, and 3 on Ethereum hit explorer API errors (Poly Network, Conic Finance, Bybit Cold Wallet). Each record's note says which.
- Class, loss and tier are editorial. Loss figures are approximate and several were not taken from the linked page. Tier is a suggestion: 1 under $10M, 2 under $50M, 3 under $150M, 4 under $500M, 5 above.
- Many incidents span several transactions. The notes say which one was chosen.
- Most postmortem links (30 of 40) are one publication, rekt.news.

## Candidates

| # | Label | Chain | Date (UTC) | Class | Approx. loss | Tier | Transaction | Postmortem |
|---|---|---|---|---|---|---|---|---|
| 1 | Parity Multisig Wallet (July 2017) | Ethereum | 2017-07-19 | access control | ~$30M (~150k ETH) | 2 | [`0x9dbf0326a03a2a3719c27be4fa69aacc9857fd231a8d9dcaede4bb083def75ec`](https://etherscan.io/tx/0x9dbf0326a03a2a3719c27be4fa69aacc9857fd231a8d9dcaede4bb083def75ec) | [openzeppelin.com](https://www.openzeppelin.com/news/on-the-parity-wallet-multisig-hack-405a8c12e8f7) |
| 2 | Parity Wallet Library Freeze | Ethereum | 2017-11-06 | access control | ~$150M to $300M frozen (~513k ETH) | 4 | [`0x47f7cff7a5e671884629c93b368cb18f58a993f4b19c2a53a8662e3f1482f690`](https://etherscan.io/tx/0x47f7cff7a5e671884629c93b368cb18f58a993f4b19c2a53a8662e3f1482f690) | [hackernoon.com](https://hackernoon.com/parity-wallet-hack-2-electric-boogaloo-e493f2365303) |
| 3 | bZx (February 2020) | Ethereum | 2020-02-15 | flash loan | ~$350K (1,193 ETH) | 1 | [`0xb5c8bd9430b6cc87a0e2fe110ece6bf527fa4f170a4bc8cd032f768fc5219838`](https://etherscan.io/tx/0xb5c8bd9430b6cc87a0e2fe110ece6bf527fa4f170a4bc8cd032f768fc5219838) | [cosimo.gitbook.io](https://cosimo.gitbook.io/ethereum-security/smart-contract-weaknesses/price-oracle-manipulation/bzx-first-hack) |
| 4 | Lendf.Me | Ethereum | 2020-04-19 | reentrancy | ~$25M, later returned | 2 | [`0x9743677ccf9a95f0a0521558d1bf853226f3a87c077d40cf3df73199ba211102`](https://etherscan.io/tx/0x9743677ccf9a95f0a0521558d1bf853226f3a87c077d40cf3df73199ba211102) | [quantstamp.com](https://quantstamp.com/blog/how-the-dforce-hacker-used-reentrancy-to-steal-25-million) |
| 5 | Harvest Finance | Ethereum | 2020-10-26 | oracle manipulation | ~$33.8M | 2 | [`0x9d093325272701d63fdafb0af2d89c7e23eaf18be1a51c580d9bce89987a2dc1`](https://etherscan.io/tx/0x9d093325272701d63fdafb0af2d89c7e23eaf18be1a51c580d9bce89987a2dc1) | [rekt.news](https://rekt.news/harvest-finance-rekt) |
| 6 | Pickle Finance | Ethereum | 2020-11-21 | logic error | ~$19.7M | 2 | [`0xe72d4e7ba9b5af0cf2a8cfb1e30fd9f388df0ab3da79790be842bfbed11087b0`](https://etherscan.io/tx/0xe72d4e7ba9b5af0cf2a8cfb1e30fd9f388df0ab3da79790be842bfbed11087b0) | [rekt.news](https://rekt.news/pickle-finance-rekt) |
| 7 | Cover Protocol | Ethereum | 2020-12-28 | logic error | ~$9.4M taken, ~$6.2M net | 1 | [`0xadf27f5dd052482d46fdf69a5208a27cc7352522c7c19bbde5aee18f6ea4373b`](https://etherscan.io/tx/0xadf27f5dd052482d46fdf69a5208a27cc7352522c7c19bbde5aee18f6ea4373b) | [rekt.news](https://rekt.news/cover-rekt) |
| 8 | Alpha Homora V2 | Ethereum | 2021-02-13 | logic error | ~$37M | 2 | [`0x7eb2436eedd39c8865fcc1e51ae4a245e89765f4c64a13200c623f676b3912f9`](https://etherscan.io/tx/0x7eb2436eedd39c8865fcc1e51ae4a245e89765f4c64a13200c623f676b3912f9) | [rekt.news](https://rekt.news/alpha-finance-rekt/) |
| 9 | Uranium Finance | BNB Chain | 2021-04-28 | logic error | ~$50M | 3 | [`0x5a504fe72ef7fc76dfeb4d979e533af4e23fe37e90b5516186d5787893c37991`](https://bscscan.com/tx/0x5a504fe72ef7fc76dfeb4d979e533af4e23fe37e90b5516186d5787893c37991) | [dn.institute](https://dn.institute/research/cyberattacks/incidents/2021-04-28-uranium-finance/) |
| 10 | Spartan Protocol | BNB Chain | 2021-05-01 | logic error | ~$30M | 2 | [`0xb64ae25b0d836c25d115a9368319902c972a0215bd108ae17b1b9617dfb93af8`](https://bscscan.com/tx/0xb64ae25b0d836c25d115a9368319902c972a0215bd108ae17b1b9617dfb93af8) | [halborn.com](https://www.halborn.com/blog/post/explained-the-spartan-protocol-hack-may-2021) |
| 11 | xToken | Ethereum | 2021-05-12 | flash loan | ~$24M | 2 | [`0x7cc7d935d895980cdd905b2a134597fb91004b5d551d6db0fb265e3d9840da22`](https://etherscan.io/tx/0x7cc7d935d895980cdd905b2a134597fb91004b5d551d6db0fb265e3d9840da22) | [rekt.news](https://rekt.news/xtoken-rekt/) |
| 12 | PancakeBunny | BNB Chain | 2021-05-19 | flash loan | ~$45M | 2 | [`0x897c2de73dd55d7701e1b69ffb3a17b0f4801ced88b0c75fe1551c5fcce6a979`](https://bscscan.com/tx/0x897c2de73dd55d7701e1b69ffb3a17b0f4801ced88b0c75fe1551c5fcce6a979) | [rekt.news](https://rekt.news/pancakebunny-rekt/) |
| 13 | Popsicle Finance | Ethereum | 2021-08-03 | logic error | ~$20M | 2 | [`0xcd7dae143a4c0223349c16237ce4cd7696b1638d116a72755231ede872ab70fc`](https://etherscan.io/tx/0xcd7dae143a4c0223349c16237ce4cd7696b1638d116a72755231ede872ab70fc) | [rekt.news](https://rekt.news/popsicle-rekt/) |
| 14 | Poly Network | Ethereum | 2021-08-10 | bridge | ~$610M across chains, largely returned | 5 | [`0xb1f70464bd95b774c6ce60fc706eb5f9e35cb5f06e6cfe7c17dcda46ffd59581`](https://etherscan.io/tx/0xb1f70464bd95b774c6ce60fc706eb5f9e35cb5f06e6cfe7c17dcda46ffd59581) | [blocksec.com](https://blocksec.com/blog/the-further-analysis-of-the-poly-network-attack) |
| 15 | Indexed Finance | Ethereum | 2021-10-14 | logic error | ~$16M | 2 | [`0x44aad3b853866468161735496a5d9cc961ce5aa872924c5d78673076b1cd95aa`](https://etherscan.io/tx/0x44aad3b853866468161735496a5d9cc961ce5aa872924c5d78673076b1cd95aa) | [rekt.news](https://rekt.news/indexed-finance-rekt/) |
| 16 | Cream Finance (October 2021) | Ethereum | 2021-10-27 | oracle manipulation | ~$130M | 3 | [`0x0fe2542079644e107cbf13690eb9c2c65963ccb79089ff96bfaf8dced2331c92`](https://etherscan.io/tx/0x0fe2542079644e107cbf13690eb9c2c65963ccb79089ff96bfaf8dced2331c92) | [rekt.news](https://rekt.news/cream-rekt-2/) |
| 17 | BadgerDAO | Ethereum | 2021-12-02 | other | ~$120M | 3 | [`0x951babdddbfbbba81bbbb7991a959d9815e80cc5d9418d10e692f41541029869`](https://etherscan.io/tx/0x951babdddbfbbba81bbbb7991a959d9815e80cc5d9418d10e692f41541029869) | [rekt.news](https://rekt.news/badger-rekt/) |
| 18 | Ronin Bridge | Ethereum | 2022-03-23 | key compromise | ~$625M | 5 | [`0xc28fad5e8d5e0ce6a2eaf67b6687be5d58113e16be590824d6cfa1a94467d0b7`](https://etherscan.io/tx/0xc28fad5e8d5e0ce6a2eaf67b6687be5d58113e16be590824d6cfa1a94467d0b7) | [rekt.news](https://rekt.news/ronin-rekt/) |
| 19 | Beanstalk | Ethereum | 2022-04-17 | flash loan | ~$182M | 4 | [`0xcd314668aaa9bbfebaf1a0bd2b6553d01dd58899c508d4729fa7311dc5d33ad7`](https://etherscan.io/tx/0xcd314668aaa9bbfebaf1a0bd2b6553d01dd58899c508d4729fa7311dc5d33ad7) | [rekt.news](https://rekt.news/beanstalk-rekt/) |
| 20 | Rari Capital Fuse Pools | Ethereum | 2022-04-30 | reentrancy | ~$80M | 3 | [`0xab486012f21be741c9e674ffda227e30518e8a1e37a5f1d58d0b0d41f6e76530`](https://etherscan.io/tx/0xab486012f21be741c9e674ffda227e30518e8a1e37a5f1d58d0b0d41f6e76530) | [rekt.news](https://rekt.news/fei-rari-rekt/) |
| 21 | Saddle Finance | Ethereum | 2022-04-30 | logic error | ~$11M | 2 | [`0x2b023d65485c4bb68d781960c2196588d03b871dc9eb1c054f596b7ca6f7da56`](https://etherscan.io/tx/0x2b023d65485c4bb68d781960c2196588d03b871dc9eb1c054f596b7ca6f7da56) | [rekt.news](https://rekt.news/saddle-finance-rekt2/) |
| 22 | Harmony Horizon Bridge | Ethereum | 2022-06-23 | key compromise | ~$100M | 3 | [`0x27981c7289c372e601c9475e5b5466310be18ed10b59d1ac840145f6e7804c97`](https://etherscan.io/tx/0x27981c7289c372e601c9475e5b5466310be18ed10b59d1ac840145f6e7804c97) | [rekt.news](https://rekt.news/harmony-rekt/) |
| 23 | Audius Governance | Ethereum | 2022-07-23 | access control | ~$6M in tokens, sold for ~$1M | 1 | [`0x4227bca8ed4b8915c7eec0e14ad3748a88c4371d4176e716e8007249b9980dc9`](https://etherscan.io/tx/0x4227bca8ed4b8915c7eec0e14ad3748a88c4371d4176e716e8007249b9980dc9) | [rekt.news](https://rekt.news/audius-rekt/) |
| 24 | Nomad Bridge | Ethereum | 2022-08-01 | bridge | ~$190M | 4 | [`0xb1fe26cc8892f58eb468f5208baaf38bac422b5752cca0b9c8a871855d63ae28`](https://etherscan.io/tx/0xb1fe26cc8892f58eb468f5208baaf38bac422b5752cca0b9c8a871855d63ae28) | [rekt.news](https://rekt.news/nomad-rekt/) |
| 25 | Wintermute | Ethereum | 2022-09-20 | key compromise | ~$160M | 4 | [`0xedd31e2a949b7957a786d44b071dbe1bc5abd5c57e269edb9ec2bf1af30e9ec4`](https://etherscan.io/tx/0xedd31e2a949b7957a786d44b071dbe1bc5abd5c57e269edb9ec2bf1af30e9ec4) | [rekt.news](https://rekt.news/wintermute-rekt-2/) |
| 26 | BNB Chain Token Hub | BNB Chain | 2022-10-06 | bridge | ~$570M minted, ~$100M moved off-chain | 5 | [`0xebf83628ba893d35b496121fb8201666b8e09f3cbadf0e269162baa72efe3b8b`](https://bscscan.com/tx/0xebf83628ba893d35b496121fb8201666b8e09f3cbadf0e269162baa72efe3b8b) | [rekt.news](https://rekt.news/bnb-bridge-rekt/) |
| 27 | BonqDAO | Polygon | 2023-02-01 | oracle manipulation | ~$120M nominal | 3 | [`0x31957ecc43774d19f54d9968e95c69c882468b46860f921668f2c55fadd51b19`](https://polygonscan.com/tx/0x31957ecc43774d19f54d9968e95c69c882468b46860f921668f2c55fadd51b19) | [blocksec.com](https://blocksec.com/blog/bonq-dao-exploited-on-polygon-120-m-stolen-due-to-flawed-logic) |
| 28 | Platypus Finance | Avalanche C-Chain | 2023-02-16 | logic error | ~$8.5M | 1 | [`0x1266a937c2ccd970e5d7929021eed3ec593a95c68a99b4920c2efa226679b430`](https://snowtrace.io/tx/0x1266a937c2ccd970e5d7929021eed3ec593a95c68a99b4920c2efa226679b430) | [rekt.news](https://www.rekt.news/platypus-finance-rekt) |
| 29 | Euler Finance | Ethereum | 2023-03-13 | logic error | ~$197M, later returned | 4 | [`0xc310a0affe2169d1f6feec1c63dbc7f7c62a887fa48795d327d4d2da2d6b111d`](https://etherscan.io/tx/0xc310a0affe2169d1f6feec1c63dbc7f7c62a887fa48795d327d4d2da2d6b111d) | [rekt.news](https://www.rekt.news/euler-rekt) |
| 30 | Curve Pools (Vyper Compiler) | Ethereum | 2023-07-30 | reentrancy | ~$69M across all affected pools | 3 | [`0xa84aa065ce61dbb1eb50ab6ae67fc31a9da50dd2c74eefd561661bfce2f1620c`](https://etherscan.io/tx/0xa84aa065ce61dbb1eb50ab6ae67fc31a9da50dd2c74eefd561661bfce2f1620c) | [rekt.news](https://www.rekt.news/curve-vyper-rekt) |
| 31 | KyberSwap Elastic | Ethereum | 2023-11-22 | logic error | ~$48M across six chains | 2 | [`0x485e08dc2b6a4b3aeadcb89c3d18a37666dc7d9424961a2091d6b3696792f0f3`](https://etherscan.io/tx/0x485e08dc2b6a4b3aeadcb89c3d18a37666dc7d9424961a2091d6b3696792f0f3) | [rekt.news](https://rekt.news/kyberswap-rekt) |
| 32 | Orbit Chain Bridge | Ethereum | 2023-12-31 | bridge | ~$81.5M | 3 | [`0xafdc36278fcef8d54824b09ec019147cfe2afd995abf6754e52d273a2c1b07ca`](https://etherscan.io/tx/0xafdc36278fcef8d54824b09ec019147cfe2afd995abf6754e52d273a2c1b07ca) | [rekt.news](https://rekt.news/orbit-bridge-rekt) |
| 33 | WOOFi | Arbitrum | 2024-03-05 | oracle manipulation | ~$8.75M | 1 | [`0x40e1b8c78083fc666cb7598efcecd0ae0af313fc41441386e4db716c2808ce07`](https://arbiscan.io/tx/0x40e1b8c78083fc666cb7598efcecd0ae0af313fc41441386e4db716c2808ce07) | [rekt.news](https://rekt.news/woo-rekt) |
| 34 | Prisma Finance | Ethereum | 2024-03-28 | logic error | ~$11.6M | 2 | [`0x00c503b595946bccaea3d58025b5f9b3726177bbdc9674e634244135282116c7`](https://etherscan.io/tx/0x00c503b595946bccaea3d58025b5f9b3726177bbdc9674e634244135282116c7) | [rekt.news](https://www.rekt.news/prismafi-rekt) |
| 35 | Sonne Finance | Optimism | 2024-05-14 | logic error | ~$20M | 2 | [`0x9312ae377d7ebdf3c7c3a86f80514878deb5df51aad38b6191d55db53e42b7f0`](https://optimistic.etherscan.io/tx/0x9312ae377d7ebdf3c7c3a86f80514878deb5df51aad38b6191d55db53e42b7f0) | [rekt.news](https://rekt.news/sonne-finance-rekt) |
| 36 | UwU Lend | Ethereum | 2024-06-10 | oracle manipulation | ~$20M | 2 | [`0x242a0fb4fde9de0dc2fd42e8db743cbc197ffa2bf6a036ba0bba303df296408b`](https://etherscan.io/tx/0x242a0fb4fde9de0dc2fd42e8db743cbc197ffa2bf6a036ba0bba303df296408b) | [rekt.news](https://rekt.news/uwulend-rekt) |
| 37 | Penpie | Ethereum | 2024-09-03 | reentrancy | ~$27M | 2 | [`0x56e09abb35ff12271fdb38ff8a23e4d4a7396844426a94c4d3af2e8b7a0a2813`](https://etherscan.io/tx/0x56e09abb35ff12271fdb38ff8a23e4d4a7396844426a94c4d3af2e8b7a0a2813) | [rekt.news](https://rekt.news/penpie-rekt) |
| 38 | Radiant Capital (October 2024) | Arbitrum | 2024-10-16 | key compromise | ~$50M | 3 | [`0x7856552db409fe51e17339ab1e0e1ce9c85d68bf0f4de4c110fc4e372ea02fb1`](https://arbiscan.io/tx/0x7856552db409fe51e17339ab1e0e1ce9c85d68bf0f4de4c110fc4e372ea02fb1) | [rekt.news](https://rekt.news/radiant-capital-rekt2) |
| 39 | Bybit Cold Wallet | Ethereum | 2025-02-21 | key compromise | ~$1.46B | 5 | [`0x46deef0f52e3a983b67abf4714448a41dd7ffd6d32d32da69d62081c68ad7882`](https://etherscan.io/tx/0x46deef0f52e3a983b67abf4714448a41dd7ffd6d32d32da69d62081c68ad7882) | [anchain.ai](https://anchain.ai/blog/bybit) |
| 40 | Balancer V2 | Ethereum | 2025-11-03 | logic error | ~$128M across chains | 3 | [`0x6ed07db1a9fe5c0794d44cd36081d6a6df103fab868cdd75d581e3bd23bc9742`](https://etherscan.io/tx/0x6ed07db1a9fe5c0794d44cd36081d6a6df103fab868cdd75d581e3bd23bc9742) | [blog.verichains.io](https://blog.verichains.io/p/balancer-exploit-small-rounding-errors) |

### Notes per candidate

1. **Parity Multisig Wallet (July 2017)**: block 4043800, sender `0xb3764761e297d6f121e79c32a65829cd1ddb4d32`, target `0xbec591de75b8699a3ba52f073428822d0bfc0d7e`. Explorer check: Blockscout. Ownership takeover call on one affected wallet; the fund move followed two blocks later.
2. **Parity Wallet Library Freeze**: block 4501969, sender `0xae7168deb525862f4fee37d987a971b385b96952`, target `0x863df6bfa4469f3ead0be8f9f2aae51c91a907b4`. Explorer check: Blockscout. Funds were frozen, not stolen.
3. **bZx (February 2020)**: block 9484688, sender `0x148426fdc4c8a51b96b4bed827907b5fa6491ad0`, target `0x4f4e0f2cb72e718fc0433222768c57e823162152`. Explorer check: Blockscout. Logic error is the alternative class.
4. **Lendf.Me**: block 9900006, sender `0xa9bf70a420d364e923c74448d9d817d3f2a77822`, target `0x538359785a8d5ab1a741a0ba94f26a800759d91d`. Explorer check: Blockscout. One of many transactions; an earlier one exists (0xced7ca81...).
5. **Harvest Finance**: block 11129514, sender `0xf224ab004461540778a914ea397c589b677e27bb`, target `0xc6028a9fa486f52efd2b95b949ac630d287ce0af`. Explorer check: Blockscout. One of several repeated transactions. Flash loan is the alternative class.
6. **Pickle Finance**: block 11303123, sender `0xbac8a476b95ec741e56561a66231f92bc88bb3a8`, target `0x2b0b02ce19c322b4dd55a3949b4fb6e9377f7913`. Explorer check: Blockscout.
7. **Cover Protocol**: block 11541219, sender `0xf05ca010d0bd620cc7c8e96e00855dde2c2943df`, target `0xe0b94a7bb45dd905c79bb1992c9879f40f1caed5`. Explorer check: Blockscout. First transaction that extracted inflated rewards.
8. **Alpha Homora V2**: block 11846627, sender `0x905315602ed9a854e325f692ff82f58799beab57`, target `0x5f5cd91070960d13ee549c9cc47e7a4cd00457bb`. Explorer check: Blockscout. Multi-transaction incident; this is step 8 of 12 in the postmortem.
9. **Uranium Finance**: block 6947154, sender `0xc47bdd0a852a88a019385ea3ff57cf8de79f019d`, target `0x2b528a28451e9853f51616f3b0f6d82af8bea6ae`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only).
10. **Spartan Protocol**: block 7048833, sender `0x3b6e77722e2bbe97c1cfa337b42c0939aeb83671`, target `0x288315639c1145f523af6d7a5e4ccf8238cd6a51`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). Block date is 1 May UTC; press dates it 2 May.
11. **xToken**: block 12419918, sender `0x07e02088d68229300ae503395c6536f09179dc3e`, target `0xc5ac25cfc2b8284e84ca47dad21cf1319f732c11`. Explorer check: Blockscout.
12. **PancakeBunny**: block 7556391, sender `0xa0acc61547f6bd066f7c9663c17a312b6ad7e187`, target `0xcc598232a75fb1b361510bce4ca39d7bc39cf498`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only).
13. **Popsicle Finance**: block 12955063, sender `0xf9e3d08196f76f5078882d98941b71c0884bea52`, target `0xdfb6fab7f4bc9512d5620e679e90d1c91c4eade6`. Explorer check: Blockscout.
14. **Poly Network**: block 12996659, sender `0xc8a65fadf0e0ddaf421f28feab69bf6e2e589963`, target `0x838bf9e95cb12dd76a54c9f9d2e3082eaf928270`. Explorer check: not confirmed (unreachable: HTTP Error 500: Internal Server Error). Ethereum-side keeper change; withdrawals followed in later transactions.
15. **Indexed Finance**: block 13417949, sender `0xba5ed1488be60ba2facc6b66c6d6f0befba22ebe`, target `0x277e851587eb5da22b52a10f4788576e68150277`. Explorer check: Blockscout. DEFI5 pool transaction; a second pool was hit separately.
16. **Cream Finance (October 2021)**: block 13499798, sender `0x24354d31bc9d90f62fe5f2454709c32049cf866b`, target `0x961d2b694d9097f35cfffa363ef98823928a330d`. Explorer check: Blockscout.
17. **BadgerDAO**: block 13724086, sender `0x1fcdb04d0c5364fbd92c73ca8af9baa72c269107`, target `0x4b92d19c11435614cd49af1b589001b7c08cd4d5`. Explorer check: Blockscout. Compromised web front end, not a contract bug. Largest single drain of many.
18. **Ronin Bridge**: block 14442835, sender `0x098b716b8aaf21512996dc57eb0615e2383e2f96`, target `0x1a2a1c938ce3ec39b6d47113c7955baa9dd454f2`. Explorer check: Blockscout. The 173,600 ETH withdrawal; a USDC withdrawal followed.
19. **Beanstalk**: block 14602790, sender `0x1c5dcdd006ea78a7e4783f9e6021c32935a10fb4`, contract-creation transaction. Explorer check: Blockscout. Contract-creation transaction. Governance takeover funded by a flash loan.
20. **Rari Capital Fuse Pools**: block 14684814, sender `0x6162759edad730152f0df8115c698a42e666157f`, target `0x32075bad9050d4767018084f0cb87b3182d36c45`. Explorer check: Blockscout. Source calls this an example transaction; one of several.
21. **Saddle Finance**: block 14684307, sender `0x63341ba917de90498f3903b199df5699b4a55ac0`, target `0x7336f819775b1d31ea472681d70ce7a903482191`. Explorer check: Blockscout.
22. **Harmony Horizon Bridge**: block 15012646, sender `0x812d8622c6f3c45959439e7ede3c580da06f8f25`, target `0x715cdda5e9ad30a0ced14940f9997ee611496de6`. Explorer check: Blockscout. First of a series of withdrawals.
23. **Audius Governance**: block 15201799, sender `0xa0c7bd318d69424603cbf91e9969870f21b8ab4c`, target `0xbdbb5945f252bc3466a319cdcc3ee8056bf2e569`. Explorer check: Blockscout. Treasury transfer transaction.
24. **Nomad Bridge**: block 15259101, sender `0xb5c55f76f90cc528b2609109ca14d8d84593590e`, target `0x5d94309e5a0090b165fa4181519701637b6daeba`. Explorer check: Blockscout. First transaction; many others copied it.
25. **Wintermute**: block 15572528, sender `0xe74b28c2eae8679e3ccc3a94d5d0de83ccb84705`, target `0x0248f752802b2cfb4373cc0c3bc3964429385c26`. Explorer check: Blockscout.
26. **BNB Chain Token Hub**: block 21957793, sender `0x489a8756c18c0b8b24ec2a2b9ff3d4d447f79bec`, target `0x0000000000000000000000000000000000002000`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). First of two mint transactions.
27. **BonqDAO**: block 38792978, sender `0xcacf2d28b2a5309e099f0c6e8c60ec3ddf656642`, target `0xed596991ac5f1aa1858da66c67f7cfa76e54b5f1`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). First of two transactions.
28. **Platypus Finance**: block 26343614, sender `0xeff003d64046a6f521ba31f39405cb720e953958`, target `0x67afdd6489d40a01dae65f709367e1b1d18a5322`. Explorer check: Routescan. Flash loan is the alternative class.
29. **Euler Finance**: block 16817996, sender `0x5f259d0b76665c337c6104145894f4d1d2758b8c`, target `0xebc29199c817dc47ba12e3f86102564d640cbf99`. Explorer check: Blockscout. Source calls this an example transaction; one of about six.
30. **Curve Pools (Vyper Compiler)**: block 17806056, sender `0x6ec21d1868743a44318c3c259a6d4953f9978538`, target `0x9420f8821ab4609ad9fa514f8d2f5344c3c0a6ab`. Explorer check: Blockscout. The pETH/ETH pool transaction; other pools were hit separately.
31. **KyberSwap Elastic**: block 18630392, sender `0x50275e0b7261559ce1644014d4b78d4aa63be836`, target `0xaf2acf3d4ab78e4c702256d214a3189a874cdc13`. Explorer check: Blockscout. Source calls this an example transaction; same hash also in a second firm's analysis.
32. **Orbit Chain Bridge**: block 18908035, sender `0x9263e7873613ddc598a701709875634819176aff`, target `0x1bf68a9d1eaee7826b3593c20a0ca93293cb489a`. Explorer check: Blockscout. First of five withdrawals; disclosed 1 January 2024. Root cause not confirmed publicly; key compromise is the alternative class.
33. **WOOFi**: block 187383545, sender `0x9961190b258897bca7a12b8f37f415e689d281c4`, contract-creation transaction. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). Contract-creation transaction.
34. **Prisma Finance**: block 19532297, sender `0x7e39e3b3ff7adef2613d5cc49558eab74b9a4202`, target `0xd996073019c74b2fb94ead236e32032405bc027c`. Explorer check: Blockscout. Access control is the alternative class.
35. **Sonne Finance**: block 120063159, sender `0xae4a7cde7c99fb98b0d5fa414aa40f0300531f43`, target `0x02fa2625825917e9b1f8346a465de1bbc150c5b9`. Explorer check: Blockscout.
36. **UwU Lend**: block 20061319, sender `0x841ddf093f5188989fa1524e7b893de64b421f47`, contract-creation transaction. Explorer check: Blockscout. Contract-creation transaction; first of three.
37. **Penpie**: block 20671820, sender `0xc0eb7e6e2b94aa43bdd0c60e645fe915d5c6eb84`, target `0x4af4c234b8cb6e060797e87afb724cfb1d320bb7`. Explorer check: Blockscout.
38. **Radiant Capital (October 2024)**: block 264477049, sender `0x0629b1048298ae9deff0f4100a31967fb3f98962`, target `0x57ba8957ed2ff2e7ae38f4935451e81ce1eefbf5`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). Arbitrum transaction; a BNB Chain one followed two minutes later.
39. **Bybit Cold Wallet**: block 21895238, sender `0x0fa09c3a328792253f8dee7116848723b72a6d2e`, target `0x1db92e2eebc8e0c075a02bea49a2935bcd2dfcf4`. Explorer check: not confirmed (unreachable: HTTP Error 500: Internal Server Error). Signers were deceived by a tampered signing interface rather than a leaked key; other is the alternative class.
40. **Balancer V2**: block 23717397, sender `0x506d1f9efe24f0d47853adca907eb8d89ae03207`, contract-creation transaction. Explorer check: Blockscout. Contract-creation transaction.

## Reserve

Passed the same on-chain checks, held back for the reason in the last column.

| # | Label | Chain | Date (UTC) | Class | Approx. loss | Tier | Transaction | Postmortem | Held back because |
|---|---|---|---|---|---|---|---|---|---|
| 1 | The DAO | Ethereum | 2016-06-17 | reentrancy | ~$60M (3.6M ETH) | 3 | [`0x0ec3f2488a93839524add10ea229e773f6bc891b4eb4794c3337d4495263790b`](https://etherscan.io/tx/0x0ec3f2488a93839524add10ea229e773f6bc891b4eb4794c3337d4495263790b) | [github.com](https://github.com/pcaversaccio/reentrancy-attacks) | needs a second published source |
| 2 | Akropolis | Ethereum | 2020-11-12 | reentrancy | ~$2M | 1 | [`0xe1f375a47172b5612d96496a4599247049f07c9a7d518929fbe296b0c281e04d`](https://etherscan.io/tx/0xe1f375a47172b5612d96496a4599247049f07c9a7d518929fbe296b0c281e04d) | [github.com](https://github.com/pcaversaccio/reentrancy-attacks) | needs a second published source |
| 3 | Warp Finance | Ethereum | 2020-12-17 | oracle manipulation | ~$7.7M, mostly recovered | 1 | [`0x8bb8dc5c7c830bac85fa48acad2505e9300a91c3ff239c9517d0cae33b595090`](https://etherscan.io/tx/0x8bb8dc5c7c830bac85fa48acad2505e9300a91c3ff239c9517d0cae33b595090) | [rekt.news](https://rekt.news/warp-finance-rekt) | small, mostly recovered |
| 4 | Compound Proposal 62 | Ethereum | 2021-09-30 | logic error | ~$80M at risk | 3 | [`0x6416ed016c39ffa23694a70d8a386c613f005be18aa0048ded8094f6165e7308`](https://etherscan.io/tx/0x6416ed016c39ffa23694a70d8a386c613f005be18aa0048ded8094f6165e7308) | [blocksec.com](https://blocksec.com/blog/the-butterfly-effect-the-compound-security-incident-caused-by-a-bugfix) | not an attack |
| 5 | Qubit Finance QBridge | BNB Chain | 2022-01-27 | bridge | ~$80M | 3 | [`0x50946e3e4ccb7d39f3512b7ecb75df66e6868b9af0eee8a7e4b61ef8a459518e`](https://bscscan.com/tx/0x50946e3e4ccb7d39f3512b7ecb75df66e6868b9af0eee8a7e4b61ef8a459518e) | [rekt.news](https://rekt.news/qubit-rekt/) | source does not call this the exploit transaction |
| 6 | Inverse Finance (April 2022) | Ethereum | 2022-04-02 | oracle manipulation | ~$15.6M | 2 | [`0x600373f67521324c8068cfd025f121a0843d57ec813411661b07edc5ff781842`](https://etherscan.io/tx/0x600373f67521324c8068cfd025f121a0843d57ec813411661b07edc5ff781842) | [theblock.co](https://www.theblock.co/news/defi/2022-04-02-defi-protocol-inverse-finance-suffers-exploit-loss-of-15-million-in-crypto-140318) | hash sourced from a news article only |
| 7 | Team Finance | Ethereum | 2022-10-27 | logic error | ~$15.8M | 2 | [`0xb2e3ea72d353da43a2ac9a8f1670fd16463ab370e563b9b5b26119b2601277ce`](https://etherscan.io/tx/0xb2e3ea72d353da43a2ac9a8f1670fd16463ab370e563b9b5b26119b2601277ce) | [rekt.news](https://rekt.news/teamfinance-rekt/) | small |
| 8 | dForce (February 2023) | Arbitrum | 2023-02-09 | reentrancy | ~$3.65M, returned | 1 | [`0x5db5c2400ab56db697b3cc9aa02a05deab658e1438ce2f8692ca009cc45171dd`](https://arbiscan.io/tx/0x5db5c2400ab56db697b3cc9aa02a05deab658e1438ce2f8692ca009cc45171dd) | [rekt.news](https://www.rekt.news/dforce-network-rekt) | small, returned |
| 9 | Hundred Finance (April 2023) | Optimism | 2023-04-15 | logic error | ~$7.4M | 1 | [`0x6e9ebcdebbabda04fa9f2e3bc21ea8b2e4fb4bf4f4670cb8483e2f0b2604f451`](https://optimistic.etherscan.io/tx/0x6e9ebcdebbabda04fa9f2e3bc21ea8b2e4fb4bf4f4670cb8483e2f0b2604f451) | [rekt.news](https://www.rekt.news/hundred-rekt2) | small |
| 10 | Level Finance | BNB Chain | 2023-05-01 | logic error | ~$1.1M | 1 | [`0xe1f257041872c075cbe6a1212827bc346df3def6d01a07914e4006ec43027165`](https://bscscan.com/tx/0xe1f257041872c075cbe6a1212827bc346df3def6d01a07914e4006ec43027165) | [rekt.news](https://www.rekt.news/level-finance-rekt) | small |
| 11 | Sturdy Finance | Ethereum | 2023-06-12 | reentrancy | ~$800K | 1 | [`0xeb87ebc0a18aca7d2a9ffcabf61aa69c9e8d3c6efade9e2303f8857717fb9eb7`](https://etherscan.io/tx/0xeb87ebc0a18aca7d2a9ffcabf61aa69c9e8d3c6efade9e2303f8857717fb9eb7) | [rekt.news](https://www.rekt.news/sturdy-rekt) | small |
| 12 | Conic Finance | Ethereum | 2023-07-21 | reentrancy | ~$3.3M | 1 | [`0x8b74995d1d61d3d7547575649136b8765acb22882960f0636941c44ec7bbe146`](https://etherscan.io/tx/0x8b74995d1d61d3d7547575649136b8765acb22882960f0636941c44ec7bbe146) | [rekt.news](https://www.rekt.news/conic-finance-rekt) | small, class unconfirmed |
| 13 | Exactly Protocol | Optimism | 2023-08-18 | access control | ~$7.2M | 1 | [`0x3d6367de5c191204b44b8a5cf975f257472087a9aadc59b5d744ffdef33a520e`](https://optimistic.etherscan.io/tx/0x3d6367de5c191204b44b8a5cf975f257472087a9aadc59b5d744ffdef33a520e) | [rekt.news](https://www.rekt.news/exactly-protocol-rekt) | small, example transaction |
| 14 | Radiant Capital (January 2024) | Arbitrum | 2024-01-02 | flash loan | ~$4.5M | 1 | [`0x1ce7e9a9e3b6dd3293c9067221ac3260858ce119ecb7ca860eac28b2474c7c9b`](https://arbiscan.io/tx/0x1ce7e9a9e3b6dd3293c9067221ac3260858ce119ecb7ca860eac28b2474c7c9b) | [quillaudits.com](https://www.quillaudits.com/blog/hack-analysis/radiant-capital-hack) | small; second entry for the same protocol |
| 15 | Abracadabra (January 2024) | Ethereum | 2024-01-30 | logic error | ~$6.5M | 1 | [`0x26a83db7e28838dd9fee6fb7314ae58dcc6aee9a20bf224c386ff5e80f7e4cf2`](https://etherscan.io/tx/0x26a83db7e28838dd9fee6fb7314ae58dcc6aee9a20bf224c386ff5e80f7e4cf2) | [rekt.news](https://rekt.news/abra-rekt/) | small |
| 16 | Seneca Protocol | Ethereum | 2024-02-28 | access control | ~$6.4M | 1 | [`0x9f3712672be7a120757d42fbe15ceefe9578914946bacbd0f3531e7fb7305576`](https://etherscan.io/tx/0x9f3712672be7a120757d42fbe15ceefe9578914946bacbd0f3531e7fb7305576) | [rekt.news](https://rekt.news/seneca-protocol-rekt) | example transaction, small |
| 17 | Hedgey Finance | Ethereum | 2024-04-19 | logic error | ~$2.1M on Ethereum, ~$44.7M including Arbitrum | 1 | [`0xa17fdb804728f226fcd10e78eae5247abd984e0f03301312315b89cae25aa517`](https://etherscan.io/tx/0xa17fdb804728f226fcd10e78eae5247abd984e0f03301312315b89cae25aa517) | [blog.verichains.io](https://blog.verichains.io/p/approval-error-vulnerability-analyzing) | two candidate transactions |

### Notes per reserve entry

1. **The DAO**: block 1718497. Explorer check: Blockscout. Weak sourcing: the hash comes from a curated incident list, not a postmortem body. Needs a second published source.
2. **Akropolis**: block 11242695. Explorer check: Blockscout. Weak sourcing: the hash comes from a curated incident list, not a postmortem body. Needs a second published source.
3. **Warp Finance**: block 11473330. Explorer check: Blockscout.
4. **Compound Proposal 62**: block 13323833. Explorer check: Blockscout. Not an attack: a faulty upgrade let users over-claim. A representative claim, not the largest.
5. **Qubit Finance QBridge**: block 14742312. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). BNB Chain side transaction; the source links it without calling it the exploit transaction.
6. **Inverse Finance (April 2022)**: block 14506359. Explorer check: Blockscout. Weak sourcing: the hash comes from a news article, not a formal postmortem.
7. **Team Finance**: block 15838225. Explorer check: Blockscout.
8. **dForce (February 2023)**: block 59527634. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). Arbitrum transaction; an Optimism one followed.
9. **Hundred Finance (April 2023)**: block 90761918. Explorer check: Blockscout. First of two transactions.
10. **Level Finance**: block 27835718. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). Source calls this an example transaction.
11. **Sturdy Finance**: block 17460610. Explorer check: Blockscout. Oracle manipulation is the alternative class.
12. **Conic Finance**: block 17740955. Explorer check: not confirmed (unreachable: HTTP Error 500: Internal Server Error). Class not confirmed from the source text.
13. **Exactly Protocol**: block 108375558. Explorer check: Blockscout. Source calls this an example transaction.
14. **Radiant Capital (January 2024)**: block 166405687. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). Logic error is the alternative class.
15. **Abracadabra (January 2024)**: block 19118660. Explorer check: Blockscout. Contract-creation transaction; first of two.
16. **Seneca Protocol**: block 19326761. Explorer check: Blockscout. Source calls this an example transaction; one of many, not established as the first.
17. **Hedgey Finance**: block 19687887. Explorer check: Blockscout. First of two Ethereum transactions on the source page.

## Dropped

| Incident | Reason |
|---|---|
| Munchables (Blast) | Could not be confirmed on-chain from this machine: no reachable RPC for the chain |
| Multichain (July 2023) | No published write-up found that contains a transaction hash |
| Non-EVM incidents | Out of scope: their transaction ids do not fit `bytes32` |

## Class counts in the 40

- reentrancy: 4
- oracle manipulation: 5
- access control: 3
- bridge: 4
- logic error: 14
- key compromise: 5
- flash loan: 4
- other: 1
