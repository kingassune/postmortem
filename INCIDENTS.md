# INCIDENTS

Dataset for the registry: **32 selected**, 49 in reserve.
Nothing here is seeded on-chain until the owner signs this list off.

## Selection rule

Set by the owner on 2026-12-18: use the incidents on the [rekt.news leaderboard](https://rekt.news/leaderboard/), plus historical hacks, including exchange drains and Bitcoin-era incidents.

- 8 historical incidents that predate the leaderboard.
- The top 24 leaderboard entries, by loss, that are on an EVM chain or Bitcoin and have a transaction confirmed as described below.
- Bitcoin entries use chain id 0 (Bitcoin has none) and the transaction id as explorers display it.
- Leaderboard entries skipped on the way down are listed under *Leaderboard entries not used*.
- Loss and tier use the leaderboard figure. Tier: 1 under $10M, 2 under $50M, 3 under $150M, 4 under $500M, 5 above.

## How each hash was confirmed

1. The hash was copied from a published write-up fetched during research.
2. `tools/build_incidents.py` re-checked every record independently: the transaction exists on the stated chain through a public RPC node, its receipt shows success, and its block date equals the date in the table. Bitcoin transactions are confirmed on mempool.space instead.
3. The same script looked the hash up through a block explorer API (Blockscout, Routescan, or Blockstream for Bitcoin) and compared the block number.

Limits the owner should know before signing:

- Step 3 succeeded for 68 of the 81 records. The rest are on chains where no keyless explorer API was reachable, or hit explorer API errors, and rest on step 2 alone. Each record's note says which.
- The transaction links point at Etherscan-family explorers, which block automated readers. The agent did not open them. Clicking each link once is the remaining human check.
- Write-ups were read through a fetch tool that summarises pages, so a hash was usually taken from a link target. On-chain date, sender and target agree with each write-up, but pages were not compared byte for byte.
- Research agents typed three hashes (The DAO, Akropolis, Poly Network) into searches from recall before finding them in a fetched page. All three were then found in a source and confirmed on-chain.
- Class is editorial. Many incidents span several transactions; the notes say which one was chosen.

## Selected

### Historical

| # | Label | Chain | Date (UTC) | Class | Loss | Tier | rekt rank | Transaction | Write-up |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Mt. Gox (March 2011) | Bitcoin | 2011-03-01 | key compromise | ~80,000 BTC, roughly $70K at the time (agent's estimate, not from the source) | 1 | historical | [`e67a0550848b7932d7796aeea16ab0e48a5cfe81c4e8cca2c5b03e0416850114`](https://mempool.space/tx/e67a0550848b7932d7796aeea16ab0e48a5cfe81c4e8cca2c5b03e0416850114) | [blog.wizsec.jp](https://blog.wizsec.jp/2020/06/mtgox-march-2011-theft.html) |
| 2 | The DAO | Ethereum | 2016-06-17 | reentrancy | ~$60M (3.6M ETH) | 3 | historical | [`0x0ec3f2488a93839524add10ea229e773f6bc891b4eb4794c3337d4495263790b`](https://etherscan.io/tx/0x0ec3f2488a93839524add10ea229e773f6bc891b4eb4794c3337d4495263790b) | [github.com](https://github.com/pcaversaccio/reentrancy-attacks) |
| 3 | Bitfinex (August 2016) | Bitcoin | 2016-08-02 | key compromise | ~$72M (119,756 BTC) | 3 | historical | [`456728cc2b98e71d22b3ff636f90e42fc26f91c41d8ed410bac98ca6916e3728`](https://mempool.space/tx/456728cc2b98e71d22b3ff636f90e42fc26f91c41d8ed410bac98ca6916e3728) | [gist.github.com](https://gist.github.com/dooglus/f4e8f49eb5dd7eb3de05428149ea3e3b) |
| 4 | Parity Multisig Wallet (July 2017) | Ethereum | 2017-07-19 | access control | ~$30M (~150k ETH) | 2 | historical | [`0x9dbf0326a03a2a3719c27be4fa69aacc9857fd231a8d9dcaede4bb083def75ec`](https://etherscan.io/tx/0x9dbf0326a03a2a3719c27be4fa69aacc9857fd231a8d9dcaede4bb083def75ec) | [openzeppelin.com](https://www.openzeppelin.com/news/on-the-parity-wallet-multisig-hack-405a8c12e8f7) |
| 5 | Parity Wallet Library Freeze | Ethereum | 2017-11-06 | access control | ~$150M to $300M frozen (~513k ETH) | 4 | historical | [`0x47f7cff7a5e671884629c93b368cb18f58a993f4b19c2a53a8662e3f1482f690`](https://etherscan.io/tx/0x47f7cff7a5e671884629c93b368cb18f58a993f4b19c2a53a8662e3f1482f690) | [hackernoon.com](https://hackernoon.com/parity-wallet-hack-2-electric-boogaloo-e493f2365303) |
| 6 | Binance (May 2019) | Bitcoin | 2019-05-07 | key compromise | ~$41M (7,074 BTC) | 2 | historical | [`e8b406091959700dbffcff30a60b190133721e5c39e89bb5fe23c5a554ab05ea`](https://mempool.space/tx/e8b406091959700dbffcff30a60b190133721e5c39e89bb5fe23c5a554ab05ea) | [securityaffairs.com](https://securityaffairs.com/85157/cyber-crime/binance-exchange-hacked.html) |
| 7 | bZx (February 2020) | Ethereum | 2020-02-15 | flash loan | ~$350K (1,193 ETH) | 1 | historical | [`0xb5c8bd9430b6cc87a0e2fe110ece6bf527fa4f170a4bc8cd032f768fc5219838`](https://etherscan.io/tx/0xb5c8bd9430b6cc87a0e2fe110ece6bf527fa4f170a4bc8cd032f768fc5219838) | [cosimo.gitbook.io](https://cosimo.gitbook.io/ethereum-security/smart-contract-weaknesses/price-oracle-manipulation/bzx-first-hack) |
| 8 | Lendf.Me | Ethereum | 2020-04-19 | reentrancy | ~$25M, later returned | 2 | historical | [`0x9743677ccf9a95f0a0521558d1bf853226f3a87c077d40cf3df73199ba211102`](https://etherscan.io/tx/0x9743677ccf9a95f0a0521558d1bf853226f3a87c077d40cf3df73199ba211102) | [quantstamp.com](https://quantstamp.com/blog/how-the-dforce-hacker-used-reentrancy-to-steal-25-million) |

### From the leaderboard

| # | Label | Chain | Date (UTC) | Class | Loss | Tier | rekt rank | Transaction | Write-up |
|---|---|---|---|---|---|---|---|---|---|
| 9 | LuBian Mining Pool | Bitcoin | 2020-12-28 | key compromise | $14.8B | 5 | 1 | [`95384d1cb51085a8ec6a8e7c31147d31ee4e241bac7ac1d6806364a98617c9e2`](https://mempool.space/tx/95384d1cb51085a8ec6a8e7c31147d31ee4e241bac7ac1d6806364a98617c9e2) | [rekt](https://rekt.news/the-one-that-got-away), [milksad.info](https://milksad.info/posts/research-update-14/) |
| 10 | Binance Hot Wallets (October 2026) | Ethereum | 2026-10-29 | key compromise | $6.43B | 5 | 2 | [`0x53bd38b816c23e74134786c29a8c18d792777998a3b9326047b583100e88e2f3`](https://etherscan.io/tx/0x53bd38b816c23e74134786c29a8c18d792777998a3b9326047b583100e88e2f3) | [rekt](https://rekt.news/binance-rekt) |
| 11 | Bybit Cold Wallet | Ethereum | 2025-02-21 | key compromise | $1.44B | 5 | 3 | [`0x46deef0f52e3a983b67abf4714448a41dd7ffd6d32d32da69d62081c68ad7882`](https://etherscan.io/tx/0x46deef0f52e3a983b67abf4714448a41dd7ffd6d32d32da69d62081c68ad7882) | [rekt](https://rekt.news/bybit-rekt), [anchain.ai](https://anchain.ai/blog/bybit) |
| 12 | Ronin Bridge | Ethereum | 2022-03-23 | key compromise | $624M | 5 | 4 | [`0xc28fad5e8d5e0ce6a2eaf67b6687be5d58113e16be590824d6cfa1a94467d0b7`](https://etherscan.io/tx/0xc28fad5e8d5e0ce6a2eaf67b6687be5d58113e16be590824d6cfa1a94467d0b7) | [rekt](https://rekt.news/ronin-rekt) |
| 13 | Poly Network | Ethereum | 2021-08-10 | bridge | $611M | 5 | 5 | [`0xb1f70464bd95b774c6ce60fc706eb5f9e35cb5f06e6cfe7c17dcda46ffd59581`](https://etherscan.io/tx/0xb1f70464bd95b774c6ce60fc706eb5f9e35cb5f06e6cfe7c17dcda46ffd59581) | [rekt](https://rekt.news/polynetwork-rekt), [blocksec.com](https://blocksec.com/blog/the-further-analysis-of-the-poly-network-attack) |
| 14 | BNB Chain Token Hub | BNB Chain | 2022-10-06 | bridge | $586M | 5 | 6 | [`0xebf83628ba893d35b496121fb8201666b8e09f3cbadf0e269162baa72efe3b8b`](https://bscscan.com/tx/0xebf83628ba893d35b496121fb8201666b8e09f3cbadf0e269162baa72efe3b8b) | [rekt](https://rekt.news/bnb-bridge-rekt) |
| 15 | Liquid Network | Bitcoin | 2026-09-06 | logic error | $320M | 4 | 10 | [`8db751a650ae2f12006b7e8c69a75e4df360e8afd6b9e05ae0b9fa6458a7b140`](https://mempool.space/tx/8db751a650ae2f12006b7e8c69a75e4df360e8afd6b9e05ae0b9fa6458a7b140) | [rekt](https://rekt.news/liquid-network-rekt) |
| 16 | DMM Bitcoin | Bitcoin | 2024-05-31 | key compromise | $304M | 4 | 11 | [`975ec405ac9dc9fa5ab8009d94d6a1fe31dff8a8127ea90d023104e52754e4d7`](https://mempool.space/tx/975ec405ac9dc9fa5ab8009d94d6a1fe31dff8a8127ea90d023104e52754e4d7) | [rekt](https://rekt.news/dmm-rekt) |
| 17 | KelpDAO | Ethereum | 2026-04-18 | bridge | $290M | 4 | 12 | [`0x1ae232da212c45f35c1525f851e4c41d529bf18af862d9ce9fd40bf709db4222`](https://etherscan.io/tx/0x1ae232da212c45f35c1525f851e4c41d529bf18af862d9ce9fd40bf709db4222) | [rekt](https://rekt.news/kelpdao-rekt) |
| 18 | WazirX Multisig | Ethereum | 2024-07-18 | key compromise | $235M | 4 | 14 | [`0x48164d3adbab78c2cb9876f6e17f88e321097fcd14cadd57556866e4ef3e185d`](https://etherscan.io/tx/0x48164d3adbab78c2cb9876f6e17f88e321097fcd14cadd57556866e4ef3e185d) | [rekt](https://rekt.news/wazirx-rekt) |
| 19 | Gala Games | Ethereum | 2024-05-20 | key compromise | $216M | 4 | 16 | [`0xa6d90abe17d17743a9cecab84bcefb0fd0bbfa0c61bba60fd2f680b0a2f077fe`](https://etherscan.io/tx/0xa6d90abe17d17743a9cecab84bcefb0fd0bbfa0c61bba60fd2f680b0a2f077fe) | [rekt](https://rekt.news/gala-games-rekt) |
| 20 | Euler Finance | Ethereum | 2023-03-13 | logic error | $197M | 4 | 18 | [`0xc310a0affe2169d1f6feec1c63dbc7f7c62a887fa48795d327d4d2da2d6b111d`](https://etherscan.io/tx/0xc310a0affe2169d1f6feec1c63dbc7f7c62a887fa48795d327d4d2da2d6b111d) | [rekt](https://rekt.news/euler-rekt) |
| 21 | BitMart Hot Wallets | Ethereum | 2021-12-04 | key compromise | $196M | 4 | 19 | [`0x6afb730976b2cf39e5ea7ce8a56c3597728e4e5923f7abae7086fb53019e81e8`](https://etherscan.io/tx/0x6afb730976b2cf39e5ea7ce8a56c3597728e4e5923f7abae7086fb53019e81e8) | [rekt](https://rekt.news/bitmart-rekt) |
| 22 | Nomad Bridge | Ethereum | 2022-08-01 | bridge | $190M | 4 | 20 | [`0xb1fe26cc8892f58eb468f5208baaf38bac422b5752cca0b9c8a871855d63ae28`](https://etherscan.io/tx/0xb1fe26cc8892f58eb468f5208baaf38bac422b5752cca0b9c8a871855d63ae28) | [rekt](https://rekt.news/nomad-rekt) |
| 23 | Beanstalk | Ethereum | 2022-04-17 | flash loan | $181M | 4 | 21 | [`0xcd314668aaa9bbfebaf1a0bd2b6553d01dd58899c508d4729fa7311dc5d33ad7`](https://etherscan.io/tx/0xcd314668aaa9bbfebaf1a0bd2b6553d01dd58899c508d4729fa7311dc5d33ad7) | [rekt](https://rekt.news/beanstalk-rekt) |
| 24 | Wintermute | Ethereum | 2022-09-20 | key compromise | $162.3M | 4 | 22 | [`0xedd31e2a949b7957a786d44b071dbe1bc5abd5c57e269edb9ec2bf1af30e9ec4`](https://etherscan.io/tx/0xedd31e2a949b7957a786d44b071dbe1bc5abd5c57e269edb9ec2bf1af30e9ec4) | [rekt](https://rekt.news/wintermute-rekt-2) |
| 25 | KuCoin Hot Wallets | Ethereum | 2020-09-25 | key compromise | $150M | 4 | 60 | [`0x4b738df5d7f12e3fa1cbe83b8165c542da461ef0c9255fc1a3f275259a92623b`](https://etherscan.io/tx/0x4b738df5d7f12e3fa1cbe83b8165c542da461ef0c9255fc1a3f275259a92623b) | [rekt](https://rekt.news/epic-hack-homie), [kucoin.com](https://www.kucoin.com/news/kucoin-ceo-livestream-recap-latest-updates-about-security-incident) |
| 26 | Compound Proposal 62 | Ethereum | 2021-09-30 | logic error | $147M | 3 | 23 | [`0x6416ed016c39ffa23694a70d8a386c613f005be18aa0048ded8094f6165e7308`](https://etherscan.io/tx/0x6416ed016c39ffa23694a70d8a386c613f005be18aa0048ded8094f6165e7308) | [rekt](https://rekt.news/compound-rekt), [blocksec.com](https://blocksec.com/blog/the-butterfly-effect-the-compound-security-incident-caused-by-a-bugfix) |
| 27 | Cream Finance (October 2021) | Ethereum | 2021-10-27 | oracle manipulation | $130M | 3 | 26 | [`0x0fe2542079644e107cbf13690eb9c2c65963ccb79089ff96bfaf8dced2331c92`](https://etherscan.io/tx/0x0fe2542079644e107cbf13690eb9c2c65963ccb79089ff96bfaf8dced2331c92) | [rekt](https://rekt.news/cream-rekt-2) |
| 28 | Balancer V2 | Ethereum | 2025-11-03 | logic error | $128M | 3 | 27 | [`0x6ed07db1a9fe5c0794d44cd36081d6a6df103fab868cdd75d581e3bd23bc9742`](https://etherscan.io/tx/0x6ed07db1a9fe5c0794d44cd36081d6a6df103fab868cdd75d581e3bd23bc9742) | [rekt](https://rekt.news/balancer-rekt2), [blog.verichains.io](https://blog.verichains.io/p/balancer-exploit-small-rounding-errors) |
| 29 | Poloniex Hot Wallets | Ethereum | 2023-11-10 | key compromise | $126M | 3 | 29 | [`0xcbf1547119ae869604585997b11d118bb423f32ae75c2fe055b7eb8d79d3ae77`](https://etherscan.io/tx/0xcbf1547119ae869604585997b11d118bb423f32ae75c2fe055b7eb8d79d3ae77) | [rekt](https://rekt.news/poloniex-rekt) |
| 30 | BonqDAO | Polygon | 2023-02-01 | oracle manipulation | $120M | 3 | 31 | [`0x31957ecc43774d19f54d9968e95c69c882468b46860f921668f2c55fadd51b19`](https://polygonscan.com/tx/0x31957ecc43774d19f54d9968e95c69c882468b46860f921668f2c55fadd51b19) | [rekt](https://rekt.news/bonq-rekt), [blocksec.com](https://blocksec.com/blog/bonq-dao-exploited-on-polygon-120-m-stolen-due-to-flawed-logic) |
| 31 | BadgerDAO | Ethereum | 2021-12-02 | other | $120M | 3 | 32 | [`0x951babdddbfbbba81bbbb7991a959d9815e80cc5d9418d10e692f41541029869`](https://etherscan.io/tx/0x951babdddbfbbba81bbbb7991a959d9815e80cc5d9418d10e692f41541029869) | [rekt](https://rekt.news/badger-rekt) |
| 32 | Harmony Horizon Bridge | Ethereum | 2022-06-23 | key compromise | $100M | 3 | 35 | [`0x27981c7289c372e601c9475e5b5466310be18ed10b59d1ac840145f6e7804c97`](https://etherscan.io/tx/0x27981c7289c372e601c9475e5b5466310be18ed10b59d1ac840145f6e7804c97) | [rekt](https://rekt.news/harmony-rekt) |

### Notes per selected incident

1. **Mt. Gox (March 2011)**: block 111194, Bitcoin transaction. Explorer check: Blockstream. The single theft transaction of the March 2011 hot-wallet theft. Not the June 2011 hack or the 2011 to 2013 drain, which have no published single transaction.
2. **The DAO**: block 1718497, sender `0x969837498944ae1dc0dcac2d0c65634c88729b2d`, target `0xc0ee9db1a9e07ca63e4ff0d5fb6f86bf68d47b89`. Explorer check: Blockscout. Weak sourcing: the hash comes from a curated incident list, not a postmortem body. Needs a second published source.
3. **Bitfinex (August 2016)**: block 423298, Bitcoin transaction. Explorer check: Blockstream. Largest transaction in an analyst's partial list; one of roughly 2,000. Source is a public gist, not a formal postmortem.
4. **Parity Multisig Wallet (July 2017)**: block 4043800, sender `0xb3764761e297d6f121e79c32a65829cd1ddb4d32`, target `0xbec591de75b8699a3ba52f073428822d0bfc0d7e`. Explorer check: Blockscout. Ownership takeover call on one affected wallet; the fund move followed two blocks later.
5. **Parity Wallet Library Freeze**: block 4501969, sender `0xae7168deb525862f4fee37d987a971b385b96952`, target `0x863df6bfa4469f3ead0be8f9f2aae51c91a907b4`. Explorer check: Blockscout. Funds were frozen, not stolen.
6. **Binance (May 2019)**: block 575013, Bitcoin transaction. Explorer check: Blockstream. The single withdrawal transaction, quoted from the exchange's own notice. Access control is the alternative class.
7. **bZx (February 2020)**: block 9484688, sender `0x148426fdc4c8a51b96b4bed827907b5fa6491ad0`, target `0x4f4e0f2cb72e718fc0433222768c57e823162152`. Explorer check: Blockscout. Logic error is the alternative class.
8. **Lendf.Me**: block 9900006, sender `0xa9bf70a420d364e923c74448d9d817d3f2a77822`, target `0x538359785a8d5ab1a741a0ba94f26a800759d91d`. Explorer check: Blockscout. One of many transactions; an earlier one exists (0xced7ca81...).
9. **LuBian Mining Pool**: block 663400, Bitcoin transaction. Explorer check: Blockstream. First transaction of a two-hour run of many. Hash is from a research write-up, not the rekt article, which links none. The leaderboard values it at today's price.
10. **Binance Hot Wallets (October 2026)**: block 26300770, sender `0x7c8601d4645b93cea45f71e118a729332e6b5ca0`, target `0x28c6c06298d514db089934071355e5743bf21d60`. Explorer check: Blockscout. The sweep the article calls the main one; 13 further Ethereum transactions were not checked.
11. **Bybit Cold Wallet**: block 21895238, sender `0x0fa09c3a328792253f8dee7116848723b72a6d2e`, target `0x1db92e2eebc8e0c075a02bea49a2935bcd2dfcf4`. Explorer check: Blockscout. Signers were deceived by a tampered signing interface rather than a leaked key; other is the alternative class.
12. **Ronin Bridge**: block 14442835, sender `0x098b716b8aaf21512996dc57eb0615e2383e2f96`, target `0x1a2a1c938ce3ec39b6d47113c7955baa9dd454f2`. Explorer check: Blockscout. The 173,600 ETH withdrawal; a USDC withdrawal followed.
13. **Poly Network**: block 12996659, sender `0xc8a65fadf0e0ddaf421f28feab69bf6e2e589963`, target `0x838bf9e95cb12dd76a54c9f9d2e3082eaf928270`. Explorer check: Blockscout. Ethereum-side keeper change; withdrawals followed in later transactions.
14. **BNB Chain Token Hub**: block 21957793, sender `0x489a8756c18c0b8b24ec2a2b9ff3d4d447f79bec`, target `0x0000000000000000000000000000000000002000`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). First of two mint transactions.
15. **Liquid Network**: block 965783, Bitcoin transaction. Explorer check: Blockstream. Federation payout on Bitcoin mainnet. No keys were compromised; bridge is the alternative class.
16. **DMM Bitcoin**: block 845859, Bitcoin transaction. Explorer check: Blockstream. The single theft transaction. Root cause was not public when the article was written.
17. **KelpDAO**: block 24908285, sender `0x4966260619701a80637cdbdac6a6ce0131f8575e`, target `0x1a44076050125825900e736c501f859c50fe728c`. Explorer check: Blockscout. Forged cross-chain message releasing bridged tokens.
18. **WazirX Multisig**: block 20331565, sender `0xd967113224c354600b3151e27aaba53e3034f372`, target `0x27fd43babfbe83a81d14665b1a6fb8030a60c9b4`. Explorer check: Blockscout. The transaction that upgraded the multisig to a malicious contract; outflows followed.
19. **Gala Games**: block 19913232, sender `0xec78b484a28a73f4f1cff23b9cd31aa12c1d9b4e`, target `0xd1d2eb1b1e90b638588728b4130137d262c87cae`. Explorer check: Blockscout. Unauthorized mint by a compromised minter account. Access control is the alternative class.
20. **Euler Finance**: block 16817996, sender `0x5f259d0b76665c337c6104145894f4d1d2758b8c`, target `0xebc29199c817dc47ba12e3f86102564d640cbf99`. Explorer check: Blockscout. Source calls this an example transaction; one of about six.
21. **BitMart Hot Wallets**: block 13742127, sender `0x68b22215ff74e3606bd5e6c1de8c2d68180c85f7`, target `0x95ad61b0a150d79219dcf64e1e6cc01f0b64c4ce`. Explorer check: Blockscout. First of many drain transactions.
22. **Nomad Bridge**: block 15259101, sender `0xb5c55f76f90cc528b2609109ca14d8d84593590e`, target `0x5d94309e5a0090b165fa4181519701637b6daeba`. Explorer check: Blockscout. First transaction; many others copied it.
23. **Beanstalk**: block 14602790, sender `0x1c5dcdd006ea78a7e4783f9e6021c32935a10fb4`, contract-creation transaction. Explorer check: Blockscout. Contract-creation transaction. Governance takeover funded by a flash loan.
24. **Wintermute**: block 15572528, sender `0xe74b28c2eae8679e3ccc3a94d5d0de83ccb84705`, target `0x0248f752802b2cfb4373cc0c3bc3964429385c26`. Explorer check: Blockscout.
25. **KuCoin Hot Wallets**: block 10933501, sender `0x2b5634c42055806a59e9107ed44d43c426e58258`, target `0xeb31973e0febf3e3d7058234a5ebbae1ab4b8c23`. Explorer check: Blockscout. First abnormal transaction per the exchange's own timeline. The leaderboard lists $45M; ordered here by the $150M the exchange first stated.
26. **Compound Proposal 62**: block 13323833, sender `0xa7b95d2a2d10028cc4450e453151181cbcac74fc`, target `0x3d9819210a31b4961b30ef54be2aed79b9c9cd3b`. Explorer check: Blockscout. Not an attack: a faulty upgrade let users over-claim. A representative claim, not the largest.
27. **Cream Finance (October 2021)**: block 13499798, sender `0x24354d31bc9d90f62fe5f2454709c32049cf866b`, target `0x961d2b694d9097f35cfffa363ef98823928a330d`. Explorer check: Blockscout.
28. **Balancer V2**: block 23717397, sender `0x506d1f9efe24f0d47853adca907eb8d89ae03207`, contract-creation transaction. Explorer check: Blockscout. Contract-creation transaction.
29. **Poloniex Hot Wallets**: block 18540957, sender `0xa910f92acdaf488fa6ef02174fb86208ad7722ba`, target `0x0a5984f86200415894821bfefc1c1de036dbf9e7`. Explorer check: Blockscout. First of many drain transactions; a plain transfer.
30. **BonqDAO**: block 38792978, sender `0xcacf2d28b2a5309e099f0c6e8c60ec3ddf656642`, target `0xed596991ac5f1aa1858da66c67f7cfa76e54b5f1`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). First of two transactions.
31. **BadgerDAO**: block 13724086, sender `0x1fcdb04d0c5364fbd92c73ca8af9baa72c269107`, target `0x4b92d19c11435614cd49af1b589001b7c08cd4d5`. Explorer check: Blockscout. Compromised web front end, not a contract bug. Largest single drain of many.
32. **Harmony Horizon Bridge**: block 15012646, sender `0x812d8622c6f3c45959439e7ede3c580da06f8f25`, target `0x715cdda5e9ad30a0ced14940f9997ee611496de6`. Explorer check: Blockscout. First of a series of withdrawals.

## Reserve

Passed the same checks. Next in leaderboard order first, then the held entries explained under *Leaderboard entries not used*.

| # | Label | Chain | Date (UTC) | Class | Loss | Tier | rekt rank | Transaction | Write-up |
|---|---|---|---|---|---|---|---|---|---|
| 1 | HECO Bridge | Ethereum | 2023-11-22 | key compromise | $99.1M | 3 | 36 | [`0xbb6fe88427c2f3bc179075109d47a805dcfedab0e475eaca0d979311873e131b`](https://etherscan.io/tx/0xbb6fe88427c2f3bc179075109d47a805dcfedab0e475eaca0d979311873e131b) | [rekt](https://rekt.news/heco-htx-rekt) |
| 2 | Orbit Chain Bridge | Ethereum | 2023-12-31 | bridge | $81.5M | 3 | 39 | [`0xafdc36278fcef8d54824b09ec019147cfe2afd995abf6754e52d273a2c1b07ca`](https://etherscan.io/tx/0xafdc36278fcef8d54824b09ec019147cfe2afd995abf6754e52d273a2c1b07ca) | [rekt](https://rekt.news/orbit-bridge-rekt) |
| 3 | Rari Capital Fuse Pools | Ethereum | 2022-04-30 | reentrancy | $80M | 3 | 40 | [`0xab486012f21be741c9e674ffda227e30518e8a1e37a5f1d58d0b0d41f6e76530`](https://etherscan.io/tx/0xab486012f21be741c9e674ffda227e30518e8a1e37a5f1d58d0b0d41f6e76530) | [rekt](https://rekt.news/fei-rari-rekt) |
| 4 | Qubit Finance QBridge | BNB Chain | 2022-01-27 | bridge | $80M | 3 | 41 | [`0x50946e3e4ccb7d39f3512b7ecb75df66e6868b9af0eee8a7e4b61ef8a459518e`](https://bscscan.com/tx/0x50946e3e4ccb7d39f3512b7ecb75df66e6868b9af0eee8a7e4b61ef8a459518e) | [rekt](https://rekt.news/qubit-rekt) |
| 5 | Curve Pools (Vyper Compiler) | Ethereum | 2023-07-30 | reentrancy | $69.3M | 3 | 44 | [`0xa84aa065ce61dbb1eb50ab6ae67fc31a9da50dd2c74eefd561661bfce2f1620c`](https://etherscan.io/tx/0xa84aa065ce61dbb1eb50ab6ae67fc31a9da50dd2c74eefd561661bfce2f1620c) | [rekt](https://rekt.news/curve-vyper-rekt) |
| 6 | Munchables | Blast | 2024-03-26 | access control | $62.5M | 3 | 45 | [`0x9a7e4d16ed15b0367b8ad677eaf1db6a2a54663610696d69e1b4aa1a08f55c95`](https://blastscan.io/tx/0x9a7e4d16ed15b0367b8ad677eaf1db6a2a54663610696d69e1b4aa1a08f55c95) | [rekt](https://rekt.news/munchables-rekt), [beosin.com](https://beosin.com/resources/analysis-of-blast-defi-project-munchables-hack) |
| 7 | AlphaPo Hot Wallets | Ethereum | 2023-07-22 | key compromise | $60M | 3 | 46 | [`0xd77012e22dbf51aceb4b759db83ef767af165c258d1c423187a6f10324d1d064`](https://etherscan.io/tx/0xd77012e22dbf51aceb4b759db83ef767af165c258d1c423187a6f10324d1d064) | [rekt](https://rekt.news/alphapo-rekt) |
| 8 | Uranium Finance | BNB Chain | 2021-04-28 | logic error | $57.2M | 3 | 48 | [`0x5a504fe72ef7fc76dfeb4d979e533af4e23fe37e90b5516186d5787893c37991`](https://bscscan.com/tx/0x5a504fe72ef7fc76dfeb4d979e533af4e23fe37e90b5516186d5787893c37991) | [rekt](https://rekt.news/uranium-rekt), [dn.institute](https://dn.institute/research/cyberattacks/incidents/2021-04-28-uranium-finance/) |
| 9 | CoinEx Hot Wallets | Ethereum | 2023-09-12 | key compromise | $54.3M | 3 | 51 | [`0xb6a07c2c591e43abc63add833aaf4d6ab47e66f05cf6b49a9dda7c2317b2d61c`](https://etherscan.io/tx/0xb6a07c2c591e43abc63add833aaf4d6ab47e66f05cf6b49a9dda7c2317b2d61c) | [rekt](https://rekt.news/coinex-rekt) |
| 10 | Radiant Capital (October 2024) | Arbitrum | 2024-10-16 | key compromise | $53M | 3 | 52 | [`0x7856552db409fe51e17339ab1e0e1ce9c85d68bf0f4de4c110fc4e372ea02fb1`](https://arbiscan.io/tx/0x7856552db409fe51e17339ab1e0e1ce9c85d68bf0f4de4c110fc4e372ea02fb1) | [rekt](https://rekt.news/radiant-capital-rekt2) |
| 11 | Infini | Ethereum | 2025-02-24 | access control | $49.5M | 2 | 55 | [`0xecb31ff694c0e6c5e5b225c261854c0749ecf5d53c698fcda61f2d8e3db8f9fc`](https://etherscan.io/tx/0xecb31ff694c0e6c5e5b225c261854c0749ecf5d53c698fcda61f2d8e3db8f9fc) | [rekt](https://rekt.news/infini-rekt) |
| 12 | Mercado Bitcoin Hot Wallets | Ethereum | 2026-11-02 | other | $48.6M | 2 | 56 | [`0xf447ad5114dd01d78847799bf82b34f9b2ac04b97bbc5a81370eb753fa81ff68`](https://etherscan.io/tx/0xf447ad5114dd01d78847799bf82b34f9b2ac04b97bbc5a81370eb753fa81ff68) | [rekt](https://rekt.news/mercado-rekt) |
| 13 | KyberSwap Elastic | Ethereum | 2023-11-22 | logic error | $48M | 2 | 57 | [`0x485e08dc2b6a4b3aeadcb89c3d18a37666dc7d9424961a2091d6b3696792f0f3`](https://etherscan.io/tx/0x485e08dc2b6a4b3aeadcb89c3d18a37666dc7d9424961a2091d6b3696792f0f3) | [rekt](https://rekt.news/kyberswap-rekt) |
| 14 | PancakeBunny | BNB Chain | 2021-05-19 | flash loan | $45M | 2 | 59 | [`0x897c2de73dd55d7701e1b69ffb3a17b0f4801ced88b0c75fe1551c5fcce6a979`](https://bscscan.com/tx/0x897c2de73dd55d7701e1b69ffb3a17b0f4801ced88b0c75fe1551c5fcce6a979) | [rekt](https://rekt.news/pancakebunny-rekt) |
| 15 | Hedgey Finance | Ethereum | 2024-04-19 | logic error | $44.7M | 2 | 62 | [`0xa17fdb804728f226fcd10e78eae5247abd984e0f03301312315b89cae25aa517`](https://etherscan.io/tx/0xa17fdb804728f226fcd10e78eae5247abd984e0f03301312315b89cae25aa517) | [rekt](https://rekt.news/hedgey-finance-rekt), [blog.verichains.io](https://blog.verichains.io/p/approval-error-vulnerability-analyzing) |
| 16 | GMX V1 | Arbitrum | 2025-07-09 | reentrancy | $42M | 2 | 64 | [`0x03182d3f0956a91c4e4c8f225bbc7975f9434fab042228c7acdc5ec9a32626ef`](https://arbiscan.io/tx/0x03182d3f0956a91c4e4c8f225bbc7975f9434fab042228c7acdc5ec9a32626ef) | [rekt](https://rekt.news/gmx-rekt) |
| 17 | Alpha Homora V2 | Ethereum | 2021-02-13 | logic error | $37.5M | 2 | 68 | [`0x7eb2436eedd39c8865fcc1e51ae4a245e89765f4c64a13200c623f676b3912f9`](https://etherscan.io/tx/0x7eb2436eedd39c8865fcc1e51ae4a245e89765f4c64a13200c623f676b3912f9) | [rekt](https://rekt.news/alpha-finance-rekt) |
| 18 | Spartan Protocol | BNB Chain | 2021-05-01 | logic error | $30.5M | 2 | 76 | [`0xb64ae25b0d836c25d115a9368319902c972a0215bd108ae17b1b9617dfb93af8`](https://bscscan.com/tx/0xb64ae25b0d836c25d115a9368319902c972a0215bd108ae17b1b9617dfb93af8) | [rekt](https://rekt.news/spartan-rekt), [halborn.com](https://www.halborn.com/blog/post/explained-the-spartan-protocol-hack-may-2021) |
| 19 | Penpie | Ethereum | 2024-09-03 | reentrancy | $27M | 2 | 83 | [`0x56e09abb35ff12271fdb38ff8a23e4d4a7396844426a94c4d3af2e8b7a0a2813`](https://etherscan.io/tx/0x56e09abb35ff12271fdb38ff8a23e4d4a7396844426a94c4d3af2e8b7a0a2813) | [rekt](https://rekt.news/penpie-rekt) |
| 20 | Harvest Finance | Ethereum | 2020-10-26 | oracle manipulation | $25M | 2 | 90 | [`0x9d093325272701d63fdafb0af2d89c7e23eaf18be1a51c580d9bce89987a2dc1`](https://etherscan.io/tx/0x9d093325272701d63fdafb0af2d89c7e23eaf18be1a51c580d9bce89987a2dc1) | [rekt](https://rekt.news/harvest-finance-rekt) |
| 21 | xToken | Ethereum | 2021-05-12 | flash loan | $24M | 2 | 94 | [`0x7cc7d935d895980cdd905b2a134597fb91004b5d551d6db0fb265e3d9840da22`](https://etherscan.io/tx/0x7cc7d935d895980cdd905b2a134597fb91004b5d551d6db0fb265e3d9840da22) | [rekt](https://rekt.news/xtoken-rekt) |
| 22 | Sonne Finance | Optimism | 2024-05-14 | logic error | $20M | 2 | 101 | [`0x9312ae377d7ebdf3c7c3a86f80514878deb5df51aad38b6191d55db53e42b7f0`](https://optimistic.etherscan.io/tx/0x9312ae377d7ebdf3c7c3a86f80514878deb5df51aad38b6191d55db53e42b7f0) | [rekt](https://rekt.news/sonne-finance-rekt) |
| 23 | Popsicle Finance | Ethereum | 2021-08-03 | logic error | $20M | 2 | 102 | [`0xcd7dae143a4c0223349c16237ce4cd7696b1638d116a72755231ede872ab70fc`](https://etherscan.io/tx/0xcd7dae143a4c0223349c16237ce4cd7696b1638d116a72755231ede872ab70fc) | [rekt](https://rekt.news/popsicle-rekt) |
| 24 | Pickle Finance | Ethereum | 2020-11-21 | logic error | $19.7M | 2 | 103 | [`0xe72d4e7ba9b5af0cf2a8cfb1e30fd9f388df0ab3da79790be842bfbed11087b0`](https://etherscan.io/tx/0xe72d4e7ba9b5af0cf2a8cfb1e30fd9f388df0ab3da79790be842bfbed11087b0) | [rekt](https://rekt.news/pickle-finance-rekt) |
| 25 | UwU Lend | Ethereum | 2024-06-10 | oracle manipulation | $19.4M | 2 | 104 | [`0x242a0fb4fde9de0dc2fd42e8db743cbc197ffa2bf6a036ba0bba303df296408b`](https://etherscan.io/tx/0x242a0fb4fde9de0dc2fd42e8db743cbc197ffa2bf6a036ba0bba303df296408b) | [rekt](https://rekt.news/uwulend-rekt) |
| 26 | Indexed Finance | Ethereum | 2021-10-14 | logic error | $16M | 2 | 112 | [`0x44aad3b853866468161735496a5d9cc961ce5aa872924c5d78673076b1cd95aa`](https://etherscan.io/tx/0x44aad3b853866468161735496a5d9cc961ce5aa872924c5d78673076b1cd95aa) | [rekt](https://rekt.news/indexed-finance-rekt) |
| 27 | Team Finance | Ethereum | 2022-10-27 | logic error | $15.8M | 2 | 113 | [`0xb2e3ea72d353da43a2ac9a8f1670fd16463ab370e563b9b5b26119b2601277ce`](https://etherscan.io/tx/0xb2e3ea72d353da43a2ac9a8f1670fd16463ab370e563b9b5b26119b2601277ce) | [rekt](https://rekt.news/teamfinance-rekt) |
| 28 | Inverse Finance (April 2022) | Ethereum | 2022-04-02 | oracle manipulation | $15.6M | 2 | 114 | [`0x600373f67521324c8068cfd025f121a0843d57ec813411661b07edc5ff781842`](https://etherscan.io/tx/0x600373f67521324c8068cfd025f121a0843d57ec813411661b07edc5ff781842) | [rekt](https://rekt.news/inverse-finance-rekt), [theblock.co](https://www.theblock.co/news/defi/2022-04-02-defi-protocol-inverse-finance-suffers-exploit-loss-of-15-million-in-crypto-140318) |
| 29 | Prisma Finance | Ethereum | 2024-03-28 | logic error | $11.6M | 2 | 125 | [`0x00c503b595946bccaea3d58025b5f9b3726177bbdc9674e634244135282116c7`](https://etherscan.io/tx/0x00c503b595946bccaea3d58025b5f9b3726177bbdc9674e634244135282116c7) | [rekt](https://rekt.news/prismafi-rekt) |
| 30 | Saddle Finance | Ethereum | 2022-04-30 | logic error | $11M | 2 | 127 | [`0x2b023d65485c4bb68d781960c2196588d03b871dc9eb1c054f596b7ca6f7da56`](https://etherscan.io/tx/0x2b023d65485c4bb68d781960c2196588d03b871dc9eb1c054f596b7ca6f7da56) | [rekt](https://rekt.news/saddle-finance-rekt2) |
| 31 | Cover Protocol | Ethereum | 2020-12-28 | logic error | $9.4M | 1 | 142 | [`0xadf27f5dd052482d46fdf69a5208a27cc7352522c7c19bbde5aee18f6ea4373b`](https://etherscan.io/tx/0xadf27f5dd052482d46fdf69a5208a27cc7352522c7c19bbde5aee18f6ea4373b) | [rekt](https://rekt.news/cover-rekt) |
| 32 | WOOFi | Arbitrum | 2024-03-05 | oracle manipulation | $8.75M | 1 | 38 | [`0x40e1b8c78083fc666cb7598efcecd0ae0af313fc41441386e4db716c2808ce07`](https://arbiscan.io/tx/0x40e1b8c78083fc666cb7598efcecd0ae0af313fc41441386e4db716c2808ce07) | [rekt](https://rekt.news/woo-rekt) |
| 33 | Platypus Finance | Avalanche C-Chain | 2023-02-16 | logic error | $8.5M | 1 | 153 | [`0x1266a937c2ccd970e5d7929021eed3ec593a95c68a99b4920c2efa226679b430`](https://snowtrace.io/tx/0x1266a937c2ccd970e5d7929021eed3ec593a95c68a99b4920c2efa226679b430) | [rekt](https://rekt.news/platypus-finance-rekt) |
| 34 | Warp Finance | Ethereum | 2020-12-17 | oracle manipulation | $7.8M | 1 | 165 | [`0x8bb8dc5c7c830bac85fa48acad2505e9300a91c3ff239c9517d0cae33b595090`](https://etherscan.io/tx/0x8bb8dc5c7c830bac85fa48acad2505e9300a91c3ff239c9517d0cae33b595090) | [rekt](https://rekt.news/warp-finance-rekt) |
| 35 | Hundred Finance (April 2023) | Optimism | 2023-04-15 | logic error | $7.4M | 1 | 173 | [`0x6e9ebcdebbabda04fa9f2e3bc21ea8b2e4fb4bf4f4670cb8483e2f0b2604f451`](https://optimistic.etherscan.io/tx/0x6e9ebcdebbabda04fa9f2e3bc21ea8b2e4fb4bf4f4670cb8483e2f0b2604f451) | [rekt](https://rekt.news/hundred-rekt2) |
| 36 | Exactly Protocol | Optimism | 2023-08-18 | access control | $7.2M | 1 | 175 | [`0x3d6367de5c191204b44b8a5cf975f257472087a9aadc59b5d744ffdef33a520e`](https://optimistic.etherscan.io/tx/0x3d6367de5c191204b44b8a5cf975f257472087a9aadc59b5d744ffdef33a520e) | [rekt](https://rekt.news/exactly-protocol-rekt) |
| 37 | Abracadabra (January 2024) | Ethereum | 2024-01-30 | logic error | $6.5M | 1 | 182 | [`0x26a83db7e28838dd9fee6fb7314ae58dcc6aee9a20bf224c386ff5e80f7e4cf2`](https://etherscan.io/tx/0x26a83db7e28838dd9fee6fb7314ae58dcc6aee9a20bf224c386ff5e80f7e4cf2) | [rekt](https://rekt.news/abra-rekt) |
| 38 | Seneca Protocol | Ethereum | 2024-02-28 | access control | $6.4M | 1 | 187 | [`0x9f3712672be7a120757d42fbe15ceefe9578914946bacbd0f3531e7fb7305576`](https://etherscan.io/tx/0x9f3712672be7a120757d42fbe15ceefe9578914946bacbd0f3531e7fb7305576) | [rekt](https://rekt.news/seneca-protocol-rekt) |
| 39 | Audius Governance | Ethereum | 2022-07-23 | access control | $6M | 1 | 191 | [`0x4227bca8ed4b8915c7eec0e14ad3748a88c4371d4176e716e8007249b9980dc9`](https://etherscan.io/tx/0x4227bca8ed4b8915c7eec0e14ad3748a88c4371d4176e716e8007249b9980dc9) | [rekt](https://rekt.news/audius-rekt) |
| 40 | Radiant Capital (January 2024) | Arbitrum | 2024-01-02 | flash loan | $4.5M | 1 | 212 | [`0x1ce7e9a9e3b6dd3293c9067221ac3260858ce119ecb7ca860eac28b2474c7c9b`](https://arbiscan.io/tx/0x1ce7e9a9e3b6dd3293c9067221ac3260858ce119ecb7ca860eac28b2474c7c9b) | [rekt](https://rekt.news/radiant-capital-rekt), [quillaudits.com](https://www.quillaudits.com/blog/hack-analysis/radiant-capital-hack) |
| 41 | Conic Finance | Ethereum | 2023-07-21 | reentrancy | $4.2M | 1 | 221 | [`0x8b74995d1d61d3d7547575649136b8765acb22882960f0636941c44ec7bbe146`](https://etherscan.io/tx/0x8b74995d1d61d3d7547575649136b8765acb22882960f0636941c44ec7bbe146) | [rekt](https://rekt.news/conic-finance-rekt) |
| 42 | dForce (February 2023) | Arbitrum | 2023-02-09 | reentrancy | $3.65M | 1 | 231 | [`0x5db5c2400ab56db697b3cc9aa02a05deab658e1438ce2f8692ca009cc45171dd`](https://arbiscan.io/tx/0x5db5c2400ab56db697b3cc9aa02a05deab658e1438ce2f8692ca009cc45171dd) | [rekt](https://rekt.news/dforce-network-rekt) |
| 43 | Akropolis | Ethereum | 2020-11-12 | reentrancy | $2M | 1 | 289 | [`0xe1f375a47172b5612d96496a4599247049f07c9a7d518929fbe296b0c281e04d`](https://etherscan.io/tx/0xe1f375a47172b5612d96496a4599247049f07c9a7d518929fbe296b0c281e04d) | [rekt](https://rekt.news/akropolis-rekt), [github.com](https://github.com/pcaversaccio/reentrancy-attacks) |
| 44 | Level Finance | BNB Chain | 2023-05-01 | logic error | $1.1M | 1 | 311 | [`0xe1f257041872c075cbe6a1212827bc346df3def6d01a07914e4006ec43027165`](https://bscscan.com/tx/0xe1f257041872c075cbe6a1212827bc346df3def6d01a07914e4006ec43027165) | [rekt](https://rekt.news/level-finance-rekt) |
| 45 | Sturdy Finance | Ethereum | 2023-06-12 | reentrancy | $0.8M | 1 | 316 | [`0xeb87ebc0a18aca7d2a9ffcabf61aa69c9e8d3c6efade9e2303f8857717fb9eb7`](https://etherscan.io/tx/0xeb87ebc0a18aca7d2a9ffcabf61aa69c9e8d3c6efade9e2303f8857717fb9eb7) | [rekt](https://rekt.news/sturdy-rekt) |
| 46 | Nesa Bridge | Ethereum | 2026-08-24 | bridge | $0.237M | 1 | 54 | [`0xd443eabd4cfa1be6ad5f7ef861db9a9f271305040615667ed336bc195af05080`](https://etherscan.io/tx/0xd443eabd4cfa1be6ad5f7ef861db9a9f271305040615667ed336bc195af05080) | [rekt](https://rekt.news/nesa-rekt) |
| 47 | Atomic Wallet | Ethereum | 2023-06-02 | key compromise | $100M | 3 | 34 | [`0x9d6903b106a948d20f6b967a6fa1c2472b73868e00ca2496fc7c1f37d4cc1d86`](https://etherscan.io/tx/0x9d6903b106a948d20f6b967a6fa1c2472b73868e00ca2496fc7c1f37d4cc1d86) | [rekt](https://rekt.news/atomic-wallet-rekt) |
| 48 | Maker Vault Phishing (August 2024) | Ethereum | 2024-08-20 | other | $55.47M | 3 | 49 | [`0xf70042bf3ae7c22f0680f8afa078c38989ed475dfbe5c8d8f30a50d4d2f45dc4`](https://etherscan.io/tx/0xf70042bf3ae7c22f0680f8afa078c38989ed475dfbe5c8d8f30a50d4d2f45dc4) | [rekt](https://rekt.news/whale-hunters-payday) |
| 49 | bZx (November 2021) | Ethereum | 2021-11-05 | key compromise | $55M | 3 | 50 | [`0xffb56ebef55a9bd4e963557bcc97594ceff97207b2aa680f7d2b9c9615cedcba`](https://etherscan.io/tx/0xffb56ebef55a9bd4e963557bcc97594ceff97207b2aa680f7d2b9c9615cedcba) | [rekt](https://rekt.news/bzx-rekt) |

### Notes per reserve entry

1. **HECO Bridge**: block 18626540, sender `0x3d655889d197125fb90dcb72e4a287a8410ed1b9`, target `0xa929022c9107643515f5c777ce9a910f0d1e490c`. Explorer check: Blockscout. First bridge withdrawal by the compromised operator. Bridge is the alternative class.
2. **Orbit Chain Bridge**: block 18908035, sender `0x9263e7873613ddc598a701709875634819176aff`, target `0x1bf68a9d1eaee7826b3593c20a0ca93293cb489a`. Explorer check: Blockscout. First of five withdrawals; disclosed 1 January 2024. Root cause not confirmed publicly; key compromise is the alternative class.
3. **Rari Capital Fuse Pools**: block 14684814, sender `0x6162759edad730152f0df8115c698a42e666157f`, target `0x32075bad9050d4767018084f0cb87b3182d36c45`. Explorer check: Blockscout. Source calls this an example transaction; one of several.
4. **Qubit Finance QBridge**: block 14742312, sender `0xeb645b4c35cf160e47f0a49c03db087c421ab545`, target `0x4d8ae68fcae98bf93299548545933c0d273ba23a`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). BNB Chain side transaction; the source links it without calling it the exploit transaction.
5. **Curve Pools (Vyper Compiler)**: block 17806056, sender `0x6ec21d1868743a44318c3c259a6d4953f9978538`, target `0x9420f8821ab4609ad9fa514f8d2f5344c3c0a6ab`. Explorer check: Blockscout. The pETH/ETH pool transaction; other pools were hit separately.
6. **Munchables**: block 1339479, sender `0x6e8836f050a315611208a5cd7e228701563d09c5`, target `0x29958e8e4d8a9899cf1a0aba5883dbc7699a5e1f`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). Withdrawal by a developer with upgrade rights. Hash is from a second firm's analysis, not the rekt article. Confirmed on a single Blast node by locating it in its block; that node no longer serves lookups by hash.
7. **AlphaPo Hot Wallets**: block 17745710, sender `0x6dfc34609a05bc22319fa4cce1d1e2929548c0d7`, target `0x040a96659fd7118259ebcd547771f6ecb9580d17`. Explorer check: Blockscout. Main ETH drain, a plain transfer; not shown to be the very first.
8. **Uranium Finance**: block 6947154, sender `0xc47bdd0a852a88a019385ea3ff57cf8de79f019d`, target `0x2b528a28451e9853f51616f3b0f6d82af8bea6ae`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only).
9. **CoinEx Hot Wallets**: block 18120510, sender `0x33ddd548fe3a082d753e5fe721a26e1ab43e3598`, target `0x8bf8cd7f001d0584f98f53a3d82ed0ba498cc3de`. Explorer check: Blockscout. First drain per the article; block time matches it to the second.
10. **Radiant Capital (October 2024)**: block 264477049, sender `0x0629b1048298ae9deff0f4100a31967fb3f98962`, target `0x57ba8957ed2ff2e7ae38f4935451e81ce1eefbf5`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). Arbitrum transaction; a BNB Chain one followed two minutes later.
11. **Infini**: block 21913141, sender `0xc49b5e5b9da66b9126c1a62e9761e6b2147de3e1`, target `0x9a79f4105a4e1a050ba0b42f25351d394fa7e1dc`. Explorer check: Blockscout. The larger of two withdrawals in the same block, made with a retained admin role.
12. **Mercado Bitcoin Hot Wallets**: block 26325283, sender `0x5cc7787778b4d20a947dcc53b41f593cfd27d548`, target `0xe485e7a70b1131216cb47ca4555c4bbb2c742478`. Explorer check: Blockscout. First and largest Ethereum drain cited. Cause not confirmed as a key leak, so classed other.
13. **KyberSwap Elastic**: block 18630392, sender `0x50275e0b7261559ce1644014d4b78d4aa63be836`, target `0xaf2acf3d4ab78e4c702256d214a3189a874cdc13`. Explorer check: Blockscout. Source calls this an example transaction; same hash also in a second firm's analysis.
14. **PancakeBunny**: block 7556391, sender `0xa0acc61547f6bd066f7c9663c17a312b6ad7e187`, target `0xcc598232a75fb1b361510bce4ca39d7bc39cf498`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only).
15. **Hedgey Finance**: block 19687887, sender `0xded2b1a426e1b7d415a40bcad44e98f47181dda2`, target `0xc793113f1548b97e37c409f39244ee44241bf2b3`. Explorer check: Blockscout. First of two Ethereum transactions on the source page.
16. **GMX V1**: block 355880237, sender `0xd4266f8f82f7405429ee18559e548979d49160f3`, target `0x75e42e6f01baf1d6022bea862a28774a9f8a4a0c`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only).
17. **Alpha Homora V2**: block 11846627, sender `0x905315602ed9a854e325f692ff82f58799beab57`, target `0x5f5cd91070960d13ee549c9cc47e7a4cd00457bb`. Explorer check: Blockscout. Multi-transaction incident; this is step 8 of 12 in the postmortem.
18. **Spartan Protocol**: block 7048833, sender `0x3b6e77722e2bbe97c1cfa337b42c0939aeb83671`, target `0x288315639c1145f523af6d7a5e4ccf8238cd6a51`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). Block date is 1 May UTC; press dates it 2 May.
19. **Penpie**: block 20671820, sender `0xc0eb7e6e2b94aa43bdd0c60e645fe915d5c6eb84`, target `0x4af4c234b8cb6e060797e87afb724cfb1d320bb7`. Explorer check: Blockscout.
20. **Harvest Finance**: block 11129514, sender `0xf224ab004461540778a914ea397c589b677e27bb`, target `0xc6028a9fa486f52efd2b95b949ac630d287ce0af`. Explorer check: Blockscout. One of several repeated transactions. Flash loan is the alternative class.
21. **xToken**: block 12419918, sender `0x07e02088d68229300ae503395c6536f09179dc3e`, target `0xc5ac25cfc2b8284e84ca47dad21cf1319f732c11`. Explorer check: Blockscout.
22. **Sonne Finance**: block 120063159, sender `0xae4a7cde7c99fb98b0d5fa414aa40f0300531f43`, target `0x02fa2625825917e9b1f8346a465de1bbc150c5b9`. Explorer check: Blockscout.
23. **Popsicle Finance**: block 12955063, sender `0xf9e3d08196f76f5078882d98941b71c0884bea52`, target `0xdfb6fab7f4bc9512d5620e679e90d1c91c4eade6`. Explorer check: Blockscout.
24. **Pickle Finance**: block 11303123, sender `0xbac8a476b95ec741e56561a66231f92bc88bb3a8`, target `0x2b0b02ce19c322b4dd55a3949b4fb6e9377f7913`. Explorer check: Blockscout.
25. **UwU Lend**: block 20061319, sender `0x841ddf093f5188989fa1524e7b893de64b421f47`, contract-creation transaction. Explorer check: Blockscout. Contract-creation transaction; first of three.
26. **Indexed Finance**: block 13417949, sender `0xba5ed1488be60ba2facc6b66c6d6f0befba22ebe`, target `0x277e851587eb5da22b52a10f4788576e68150277`. Explorer check: Blockscout. DEFI5 pool transaction; a second pool was hit separately.
27. **Team Finance**: block 15838225, sender `0x161cebb807ac181d5303a4ccec2fc580cc5899fd`, target `0xcff07c4e6aa9e2fec04daaf5f41d1b10f3adadf4`. Explorer check: Blockscout.
28. **Inverse Finance (April 2022)**: block 14506359, sender `0x117c0391b3483e32aa665b5ecb2cc539669ea7e9`, target `0xea0c959bbb7476ddd6cd4204bdee82b790aa1562`. Explorer check: Blockscout. Weak sourcing: the hash comes from a news article, not a formal postmortem.
29. **Prisma Finance**: block 19532297, sender `0x7e39e3b3ff7adef2613d5cc49558eab74b9a4202`, target `0xd996073019c74b2fb94ead236e32032405bc027c`. Explorer check: Blockscout. Access control is the alternative class.
30. **Saddle Finance**: block 14684307, sender `0x63341ba917de90498f3903b199df5699b4a55ac0`, target `0x7336f819775b1d31ea472681d70ce7a903482191`. Explorer check: Blockscout.
31. **Cover Protocol**: block 11541219, sender `0xf05ca010d0bd620cc7c8e96e00855dde2c2943df`, target `0xe0b94a7bb45dd905c79bb1992c9879f40f1caed5`. Explorer check: Blockscout. First transaction that extracted inflated rewards.
32. **WOOFi**: block 187383545, sender `0x9961190b258897bca7a12b8f37f415e689d281c4`, contract-creation transaction. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). Contract-creation transaction.
33. **Platypus Finance**: block 26343614, sender `0xeff003d64046a6f521ba31f39405cb720e953958`, target `0x67afdd6489d40a01dae65f709367e1b1d18a5322`. Explorer check: Routescan. Flash loan is the alternative class.
34. **Warp Finance**: block 11473330, sender `0xebc6bd6ac2c9ad4adf4ba57e9f709b8b9cf03c40`, target `0xdf8bee861227ffc5eea819c332a1c170ae3dbacb`. Explorer check: Blockscout.
35. **Hundred Finance (April 2023)**: block 90761918, sender `0x155da45d374a286d383839b1ef27567a15e67528`, target `0x978d0ce23869ec666bfde9868a8514f3d2754982`. Explorer check: Blockscout. First of two transactions.
36. **Exactly Protocol**: block 108375558, sender `0x3747dbbcb5c07786a4c59883e473a2e38f571af9`, target `0x6dd61c69415c8ecab3fefd80d079435ead1a5b4d`. Explorer check: Blockscout. Source calls this an example transaction.
37. **Abracadabra (January 2024)**: block 19118660, sender `0x87f585809ce79ae39a5fa0c7c96d0d159eb678c9`, contract-creation transaction. Explorer check: Blockscout. Contract-creation transaction; first of two.
38. **Seneca Protocol**: block 19326761, sender `0x94641c01a4937f2c8ef930580cf396142a2942dc`, target `0xbc83f2711d0749d7454e4a9d53d8594df0377c05`. Explorer check: Blockscout. Source calls this an example transaction; one of many, not established as the first.
39. **Audius Governance**: block 15201799, sender `0xa0c7bd318d69424603cbf91e9969870f21b8ab4c`, target `0xbdbb5945f252bc3466a319cdcc3ee8056bf2e569`. Explorer check: Blockscout. Treasury transfer transaction.
40. **Radiant Capital (January 2024)**: block 166405687, sender `0x826d5f4d8084980366f975e10db6c4cf1f9dde6d`, target `0x39519c027b503f40867548fb0c890b11728faa8f`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). Logic error is the alternative class.
41. **Conic Finance**: block 17740955, sender `0x8d67db0b205e32a5dd96145f022fa18aae7dc8aa`, target `0x743599ba5cfa3ce8c59691af5ef279aaafa2e4eb`. Explorer check: Blockscout. Class not confirmed from the source text.
42. **dForce (February 2023)**: block 59527634, sender `0xe0d551017c0111ac11108641771897aa33b2817c`, target `0xee29b6aee6e4783db176946e4e8f1e5fdcd446a7`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). Arbitrum transaction; an Optimism one followed.
43. **Akropolis**: block 11242695, sender `0x9f26ae5cd245bfeeb5926d61497550f79d9c6c1c`, target `0xe2307837524db8961c4541f943598654240bd62f`. Explorer check: Blockscout. Weak sourcing: the hash comes from a curated incident list, not a postmortem body. Needs a second published source.
44. **Level Finance**: block 27835718, sender `0x61bbd8c1bc09c4f4549f3f77be5ad61a9929412e`, target `0xf08a01d2cace301ae69f07af5fdfb2336da2f629`. Explorer check: not confirmed (no keyless explorer API for this chain; RPC nodes only). Source calls this an example transaction.
45. **Sturdy Finance**: block 17460610, sender `0x1e8419e724d51e87f78e222d935fbbdeb631a08b`, target `0x0b09c86260c12294e3b967f0d523b4b2bcdfbeab`. Explorer check: Blockscout. Oracle manipulation is the alternative class.
46. **Nesa Bridge**: block 25824555, sender `0x74cae0ecc47b02ed9b9d32e000fd70b9417970c5`, target `0xc005dc82818d67af737725bd4bf75435d065d239`. Explorer check: Blockscout. Ethereum-side delivery of the bridged tokens; the root-cause transaction is on another chain. Ordered by realised proceeds, not the leaderboard's nominal figure.
47. **Atomic Wallet**: block 17395844, sender `0xb02dab4490fec2deaecc336f8b8b5e10dd8c6072`, target `0x391628df29ac2b66c11ae9515289a26be06a6340`. Explorer check: Blockscout. Earliest linked drain of one user wallet; one of many across chains.
48. **Maker Vault Phishing (August 2024)**: block 20573139, sender `0x5d4b2a02c59197eb2cae95a6df9fe27af60459d4`, target `0x2129f8a9b6c3092a600da82ce859b7a9a69983e4`. Explorer check: Blockscout. One victim signed away ownership of a vault; no protocol bug.
49. **bZx (November 2021)**: block 13556759, sender `0x74487eed1e67f4787e8c0570e8d5d168a05254d4`, target `0x6b093998d36f2c7f0cc359441fbb24cc629d5ff0`. Explorer check: Blockscout. A follow-on borrow on Ethereum, not the initial drain on other chains.

## Leaderboard entries not used

Entries ranked above the last selected one that are not in the selection, and why.

| rekt rank | Entry | Why not selected |
|---|---|---|
| 34 | Atomic Wallet | Verified, held in reserve: drain of many user wallets, no single transaction |
| 7 | SBF Mask Off (FTX wallets) | No write-up links a transaction, only addresses |
| 8 | Bitget (2026) | Article links no transaction |
| 24 | Vulcan Forged | No write-up contains a transaction hash; many user wallets |
| 28 | Multichain | No write-up contains a transaction hash |
| 30 | Tectonic (2026) | Article links no transaction; the chain was rolled back |
| 25 | Cold Card (2026) | No single transaction: about 1,200 addresses swept |
| 9, 13, 33 | Wormhole, Drift Protocol, Mango Markets | Not researched: Solana, whose transaction ids are 64 bytes and do not fit `bytes32` (chain per the agent's own knowledge) |
| 15, 17 | Cetus, Mixin Network | Not researched: neither EVM nor Bitcoin (per the agent's own knowledge) |

Lower-ranked entries that were researched and could not be used: Ascendex, Phemex, BTCTurk and EasyFi (no transaction linked in any write-up).
Historical incidents that could not be used: Upbit 2019 and Bitstamp 2015 (no write-up names a transaction).
In reserve by an ordering decision: Woofi (leaderboard shows $85M, the article about $8.75M), Nesa (about $237K realised against $50M nominal),
bZx November 2021 (the only linked transaction is a follow-on) and one phishing case.

## Class counts in the selection

- reentrancy: 2
- oracle manipulation: 2
- access control: 2
- bridge: 4
- logic error: 4
- key compromise: 15
- flash loan: 2
- other: 1

## Tier counts in the selection

- tier 1: 2
- tier 2: 3
- tier 3: 9
- tier 4: 12
- tier 5: 6
