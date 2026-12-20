# Review brief

For an independent reviewer (human or agent) picking this repo up cold. Written by the
agent that built it, on 2026-12-20, so treat the self-assessment as a claim to check.

## What this is

A fully on-chain ERC-721 collection for Base: 256 historic crypto security incidents,
8 editions each, 2,048 tokens. Each image is an SVG drawn by a contract from the
incident's public transaction hash. No proxy, nothing changeable after `lock()`.
The original brief is `WORK_ORDER.md`; later owner decisions are in `README.md`.

Read `docs/HOW_IT_WORKS.md` first: it explains how a row of the incident list becomes
eight artworks, field by field, with a worked example you can check.

## State

| Part | State |
|---|---|
| Renderer and look | Done, look approved by owner |
| Incident dataset | 278 verified, 256 selected. Only the first 32 were signed off by the owner |
| Contracts and tests | Done, 44 tests pass (`docs/TEST_REPORT.md`) |
| Deploy script, live checker, mint page, runbook | Done and rehearsed on a local chain only. Nothing is deployed to any public network |
| Independent review | None yet. This is the first request for one |

## What to run

```bash
git submodule update --init --recursive
forge build
forge test --threads 2            # about 6 minutes; the tokenURI sweeps are slow
forge script script/ContactSheet.s.sol
python3 tools/build_incidents.py --recheck   # re-verifies every transaction, read-only, no keys
```

## Where the author thinks it is weak

Contracts (`src/`):

1. Nobody but the author has read the contracts, and the author wrote the tests.
2. Mint order is sequential and public. A buyer can see which incident comes next and
   time a purchase to get it. The first tokens are the early Bitcoin incidents, which are
   the sparsest images. There is no shuffle. Is that acceptable, or should order be randomised?
3. Price freezes at `lock()` and minting only opens after `lock()`. If the price turns
   out wrong, it cannot be changed. Check that this trade-off is intended and documented.
4. Royalties and `withdraw()` go to `owner()`. Ownership can still be transferred after
   lock (only renouncing is disabled), so the royalty receiver is not strictly immutable.
   Check this against the work order's "nothing mutable after lock".
5. The per-wallet cap of 2 does not stop one person using many wallets, and it needs at
   least 1,011 wallets to sell out. The cap and the reserve size (up to 208) are open owner decisions.
6. `tokenURI` costs up to about 6M gas as an `eth_call`. Check that the marketplaces and
   indexers that matter on Base will serve it.
7. The SVG well-formedness test is a tag-balance check written in Solidity, not a real
   XML parser. Run the output through a strict parser and through real renderers.
8. Label validation in `IncidentRegistry.seed` is the only thing between a label and the
   JSON and SVG output. Try to break the JSON or inject markup with a hostile label.

Dataset (`INCIDENTS.md`, `incidents/`):

9. Every hash was re-checked on-chain by script, but an explorer cross-check exists for
   only some chains, and no human has opened the explorer links.
10. For a number of incidents the transaction is a setup step, an example, a minor leg or
    a later fund movement, because that was all the write-up linked. The per-record notes
    say which. Decide whether those belong.
11. Class and loss tier are editorial. Class was a first pass. Tiers come from the
    rekt.news leaderboard figure; four entries have no figure and default to tier 1.
12. A few entries are insider exits or rug pulls, not hacks, and one is an individual's
    wallet theft (labelled without a name).
13. Labels are names of real projects and companies, used factually. The work order says
    no third-party trademarks. Someone should decide whether plain names in metadata are fine.
14. `incidents/rekt_leaderboard.json` and the ordering derive from rekt.news. Check that
    reuse and attribution are adequate.
15. Bitcoin uses chain id 0 by this project's own convention. Hedera's entry uses its
    "EVM-compatible" hash.

Repo:

16. No CI. The mutation check was not repeated after the resize to 256.
17. The mint page (`mint/`) was tested only in a headless browser with a simulated wallet.
    It ships a 343 KB bundled copy of viem; check the bundle matches the published package.
18. `script/Deploy.s.sol` makes the broadcaster the owner of everything. Check the
    ordering (seed, lock registry, deploy, set renderer, lock) and the `LOCK=false` path.

## What the reviewer should not do

Same rules as the work order: no private keys or seed phrases, no exploit code or attack
reproduction in the repo, no marketing copy that implies investment value, no new
dependencies without asking the owner.
