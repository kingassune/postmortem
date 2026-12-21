# Deploy runbook

For the owner. The agent does not run any of the mainnet steps and never sees your key.
Everything here was rehearsed on a local chain with the same script: 14 transactions.
(The gas total was not re-measured after the renderer and `lock()` changed.)

## What gets deployed

| Contract | What it is |
|---|---|
| `IncidentRegistry` | The 256 records. Seeded in 8 transactions, then locked for good |
| `Renderer` | Draws the SVG. No storage, no owner |
| `Postmortem` | The ERC-721. Mints, serves `tokenURI`, pays out to the owner |

The wallet that broadcasts becomes the owner of the registry and the token, receives the
reserve, and receives royalties and `withdraw()`. The token uses two-step ownership: a later
`transferOwnership(new)` only takes effect when `new` calls `acceptOwnership()`.

## Decide before you start

These cannot be changed once the token is locked, and the name, symbol and reserve cannot
be changed after deployment at all.

| Setting | Variable | Notes |
|---|---|---|
| Name | `TOKEN_NAME` | Default `POSTMORTEM`. 1 to 64 printable ASCII characters, none of `" \ < > &`; the constructor reverts otherwise |
| Symbol | `TOKEN_SYMBOL` | Default `PMRT`. Same rule |
| Mint price | `PRICE_WEI` | In wei. 0.001 ETH is `1000000000000000` |
| Reserve | `RESERVE_IDS` | Comma-separated token ids, at most 208. Token id = incident number x 8 + edition (0-7), with incidents numbered from 0 in `INCIDENTS.md` order |
| The 256 incidents | `src/IncidentData.sol` | Generated from `incidents/verified.json`. To change the list, class or tier, edit that file, run `python3 tools/gen_incident_data.py`, `forge fmt`, `forge test` |

The per-wallet cap (2), supply (2,048) and royalty (5%) are constants in `src/Postmortem.sol`.
Change them there and rerun the tests if you want different values. The cap counts addresses,
not people: someone who uses many wallets can mint as many as they like, so do not rely on it
to spread the supply. Ids are minted in a fixed public shuffled order (`idAt`, `nextIds`), not 0, 1, 2, ...;
the order is not secret.

## One-time setup

```bash
git clone --recurse-submodules https://github.com/kingassune/postmortem && cd postmortem
forge build && forge test --threads 2     # expect 60 passed
```

Put your deploying key into Foundry's encrypted keystore (you will be asked for the key
and a password; neither is written to disk in the clear):

```bash
cast wallet import postmortem-owner --interactive
```

With a Ledger, skip that and replace `--account postmortem-owner` below with `--ledger`.

## 1. Rehearse on Base Sepolia

Get a little test ETH for your wallet from a Base Sepolia faucet, then:

```bash
export RPC=https://sepolia.base.org
PRICE_WEI=1000000000000000 RESERVE_IDS=0,8,16 \
forge script script/Deploy.s.sol --rpc-url $RPC --account postmortem-owner --broadcast --slow
```

The script prints the three addresses. Verify the source (no API key needed):

```bash
V="--verifier blockscout --verifier-url https://base-sepolia.blockscout.com/api/"
forge verify-contract <registry> src/IncidentRegistry.sol:IncidentRegistry $V --constructor-args $(cast abi-encode "c(address)" <owner>)
forge verify-contract <renderer> src/Renderer.sol:Renderer $V
forge verify-contract <token> src/Postmortem.sol:Postmortem $V --guess-constructor-args --rpc-url $RPC
```

If Blockscout answers "Too many requests", verify through Sourcify instead
(this is what the 2026-12-20 testnet run needed for the token):

```bash
forge verify-contract <token> src/Postmortem.sol:Postmortem --verifier sourcify --chain 84532
```

Check the deployment from the chain:

```bash
python3 tools/live_check.py $RPC <token>
```

It must report: 256 records match, every minted token's metadata parses, every setter
reverts. It also writes `art/live-contact-sheet.html`, drawn from the deployed contracts.
Open it and look.

Then put the token address in `mint/config.js` (chain id 84532), serve the `mint` folder
and mint one token through the page.

## 2. Mainnet

Only after the rehearsal looks right and you have signed off the incident list.

Dry run first. This simulates against Base and sends nothing:

```bash
export RPC=https://mainnet.base.org
PRICE_WEI=<price> RESERVE_IDS=<ids> TOKEN_NAME=<name> TOKEN_SYMBOL=<symbol> \
forge script script/Deploy.s.sol --rpc-url $RPC --account postmortem-owner
```

Read the printed owner, price and reserve count. The gas estimate is shown at the end;
at typical Base fees the whole deployment costs well under 0.01 ETH, but check the figure
on the day.

If you want to inspect the live contracts before making them permanent, add `LOCK=false`.
The token then stays unlocked: minting is closed, and you can still call `setPrice` and
`setRenderer`. When satisfied, lock it yourself:

```bash
cast send <token> "lock()" --rpc-url $RPC --account postmortem-owner
```

Broadcast (same command as the dry run, plus two flags):

```bash
PRICE_WEI=<price> RESERVE_IDS=<ids> TOKEN_NAME=<name> TOKEN_SYMBOL=<symbol> \
forge script script/Deploy.s.sol --rpc-url $RPC --account postmortem-owner --broadcast --slow
```

If it stops partway (network error, fee spike), rerun the same command with `--resume`.
Do not start again from scratch unless you intend to abandon the first set of contracts.

Then verify and check, as on testnet, with
`--verifier-url https://base.blockscout.com/api/` and the mainnet RPC.

Finally set `mint/config.js` to chain id 8453 and the token address, and publish the
`mint` folder on any static host.

## What is permanent

- The registry records, once the registry is locked (the script locks it).
- The price and the renderer, once the token is locked. Minting only opens at that point.
  `lock()` refuses a renderer address with no code or one that returns nothing for incident 0.
- The mint order (`idAt`) and the collection image (`contractURI`, incident 17 edition 1).
- Name, symbol, supply, per-wallet cap, royalty rate, reserve: fixed at deployment.

What can still change, also after lock: the owner address, through `transferOwnership` and
the new address's `acceptOwnership`. The royalty recipient and the address `withdraw()` pays
follow the owner, so whoever holds the owner key at any time can redirect both. Ownership
cannot be renounced, and the owner cannot change art, price, supply or the mint order. Keep the
owner key safe; a lost key means nobody can withdraw.

## After the mint

```bash
cast send <token> "withdraw()" --rpc-url $RPC --account postmortem-owner   # sends the balance to the owner
```

## If something looks wrong

- Before the token is locked: deploy a corrected renderer and call `setRenderer`, or fix the price with `setPrice`.
- A wrong record in a locked registry, or anything wrong after the token is locked, cannot
  be repaired. Deploy a fresh set and abandon the old one. This is why the rehearsal and the
  `LOCK=false` inspection exist.
