# POSTMORTEM site

The public site: the Atlas (all 256 incidents), a view per incident with its sourced record, and the
mint panel. Static files, no framework, no build step to serve, no third-party requests.
It supersedes `mint/`, which is kept as the source of the contract address and the wallet library.

## Files

| Path | What it is |
|---|---|
| `index.html`, `css/site.css` | Page and styles. One dark theme. System fonts only. |
| `js/app.js` | Atlas, incident view, routing (`#i17` = incident 17, `#t136` = token 136). |
| `js/mint.js` | Contract reads and the mint transaction. Loaded only when a visitor asks for it. |
| `data/incidents.json`, `data/meta.json` | **Generated.** One record per incident; counts and input digests. |
| `vendor/rawglitch.js` | **Copied** from `art/reference/rawglitch2.js`. Draws every plate in the browser. |
| `vendor/config.js` | **Copied** from `mint/config.js`. Chain id and token address. |
| `vendor/viem.bundle.js` | **Copied** from `mint/viem.bundle.js` (see `mint/README.md` for how it was built). |

Do not edit the generated or copied files. Edit the source and rebuild.

## Rebuild the data

```bash
python3 tools/build_site_data.py           # writes site/data/* and site/vendor/*
python3 tools/build_site_data.py --check   # exits 1 if anything under site/ is out of date
```

Run it after any change to `incidents/verified.json`, `creative/narratives/`, `creative/HISTORICAL_PILOT.json`,
`creative/review/ledger.json`, `art/reference/rawglitch2.js` or `mint/config.js`. Python 3 standard library
only. The output is deterministic. The script stops with an error if an incident has neither a narrative nor an
explicit pending record, if a narrative or ledger entry does not match its incident, or if a link is not http(s).

If `creative/review/ledger.json` is absent, the Verification blocks are left out of the site. Nothing else changes.

## Serve locally

```bash
python3 -m http.server -d site 8080    # then open http://localhost:8080/
```

The page must be served over http(s). Opened as a file, browsers block its modules and data.

## Deploy

Copy the contents of `site/` to any static host. There is nothing to compile. `README.md` need not be published.
The page carries a Content-Security-Policy `<meta>` tag: scripts and styles from its own origin only, images
from its own origin and `blob:` (the plates), network calls to its own origin and the public Base endpoints
(`sepolia.base.org`, `mainnet.base.org`). If the host can send headers, sending the same policy as a header is better.

## After a new contract deployment

1. Put the new chain id and token address in `mint/config.js`. That file is the single source.
2. Run `python3 tools/build_site_data.py`. It copies the config into `site/vendor/`.
3. If the deployed renderer now returns the same drawing as `art/reference/rawglitch2.js`, delete the second and
   third sentences of the paragraph `id="m-testnote"` in `index.html` (they say the test contract carries an earlier
   routine). That paragraph is shown only when the chain is not Base mainnet.
4. If the contract's supply, per-wallet limit or `mint` signature changed, update the constants and ABI at the top
   of `js/mint.js` and the wording in the Mint section of `index.html`.
5. If the network's public RPC host is not one of the two above, add it to `connect-src` in the `<meta>` tag.
6. Serve locally, press **Read contract**, and check supply and price against the explorer.

## What the page does and does not do

- Until a visitor presses **Read contract**, **Check on-chain** or **Connect wallet**, the page requests only its
  own files. After that it reads through the chain's public RPC endpoint and talks to the visitor's wallet.
- Token ids are issued in order by the contract (`src/Postmortem.sol`, `mint`), skipping ids reserved at
  deployment. A buyer cannot choose a token. The page says so and only reports whether the token on screen exists.
- Atlas tiles are still frames of the same SVG (the `<animate>` element is removed for display). The large plate
  moves unless the visitor pauses it or has asked the system for reduced motion.
- Narratives are shown as proposed records with their confidence, disputes and sources. Loss tiers and loss
  figures from the listing are not shown.
