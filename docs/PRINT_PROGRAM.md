# Print program (holders only)

Status: decided 2026-12-21 that official prints are for token holders only. Not built. No lab has been
chosen, no account opened, no proof printed.

## What a holder gets

A certified print of the plate they hold. The certificate states the token number, incident, reading,
transaction reference, contract address, network, size, paper and print date.

The art is CC0, so anyone may print it. What is reserved for holders is the official print and its certificate.
Say this plainly wherever prints are offered. Make no claim about value.

## Order flow

1. The holder connects a wallet and picks one of their tokens and a size.
2. The order service issues a one-time message naming the token, size, network and expiry. The wallet signs it.
   Signing costs nothing and moves nothing.
3. The service checks the signature (including contract wallets, ERC-1271), then reads `ownerOf(token)` from
   the chain. It checks again just before the job goes to the lab.
4. The service makes the print file from the token's own `tokenURI`, with the animation removed.
5. The holder pays. The lab prints and ships without the project holding stock.

The check must run on a server. The public site is static, and a check made only in the browser can be bypassed.
That server does not exist yet. It needs no private key that can move funds.

## Print file

- Square, sRGB, PNG. The plate is a vector drawing, but its filters are rendered to pixels, so make the file once
  at the final size and approve that file. Different renderers draw the rough edges slightly differently.
- One test render of The DAO at 4,000 px was sharp in the area inspected. That is 100 dpi at 40 in.
- Target 150 dpi: 3,600 px at 24 in, 6,000 px at 40 in, 8,850 px at 59 in. The two larger sizes are untested.
- Saturated cyan, red and blue may print duller than on screen. Order a proof before offering any size.

## Proposed sizes

| Size | Format |
|---|---|
| 24 x 24 in | Framed giclee, cotton paper |
| 40 x 40 in | Framed giclee, cotton paper |
| 59 x 59 in | Giclee; near the published width limit of the lab researched |

## Privacy

The lab needs a name and address to ship. Collect them only at checkout, pass them to the lab, never write them on
chain or in the certificate record, and delete them once delivery is settled.

## OWNER DECISION

- One certified print per token and size, ever, or a new one for each later holder. Proposed: one ever, recorded publicly by
  token and size only, so a certificate stays unique.
- Lab, sizes, prices, countries served, and who handles returns and tax.
