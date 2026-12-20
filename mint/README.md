# Mint page

One static page. No build step, no analytics, no third-party scripts.

- `index.html`: the page.
- `config.js`: chain id and token address. Edit after each deploy.
- `viem.bundle.js`: viem 2.58.14 (MIT) bundled into one file so the page loads nothing from a CDN.
  Rebuild with `npx esbuild entry.js --bundle --format=esm --minify --target=es2022`, where `entry.js`
  re-exports `createPublicClient, createWalletClient, custom, http, formatEther, parseEventLogs`
  from `viem` and `base, baseSepolia` from `viem/chains`.

Serve the folder from any static host, or locally with `python3 -m http.server -d mint 8080`.
The page reads through the chain's public RPC endpoint and sends transactions only through the
visitor's own wallet.
