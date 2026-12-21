// Contract reads and the mint transaction. Loaded on demand by app.js, so the page makes no
// RPC request and loads no wallet code until the visitor asks. Logic carried over from mint/index.html.
import { createPublicClient, createWalletClient, custom, http, formatEther, parseEventLogs, base, baseSepolia } from "../vendor/viem.bundle.js";
import { CONFIG } from "../vendor/config.js";

const chain = CONFIG.chainId === 8453 ? base : baseSepolia;
const abi = [
  { type: "function", name: "price", stateMutability: "view", inputs: [], outputs: [{ type: "uint256" }] },
  { type: "function", name: "totalSupply", stateMutability: "view", inputs: [], outputs: [{ type: "uint256" }] },
  { type: "function", name: "locked", stateMutability: "view", inputs: [], outputs: [{ type: "bool" }] },
  { type: "function", name: "mintedBy", stateMutability: "view", inputs: [{ type: "address" }], outputs: [{ type: "uint256" }] },
  { type: "function", name: "ownerOf", stateMutability: "view", inputs: [{ type: "uint256" }], outputs: [{ type: "address" }] },
  { type: "function", name: "mint", stateMutability: "payable", inputs: [{ type: "uint256" }], outputs: [] },
  { type: "function", name: "nextIds", stateMutability: "view", inputs: [{ type: "uint256" }], outputs: [{ type: "uint256[]" }] },
  { type: "event", name: "Transfer", inputs: [{ type: "address", indexed: true, name: "from" }, { type: "address", indexed: true, name: "to" }, { type: "uint256", indexed: true, name: "tokenId" }] },
];
// Constants of src/Postmortem.sol.
const MAX_SUPPLY = 2048n, MAX_PER_WALLET = 2n;

const pub = createPublicClient({ chain, transport: http() });
const token = { address: CONFIG.token, abi };
let wallet = null, account = null, price = 0n, left = MAX_PER_WALLET;

/** Price, supply and lock state; plus this wallet's count when one is connected. */
export async function readState() {
  const [p, supply, locked] = await Promise.all(["price", "totalSupply", "locked"].map((functionName) => pub.readContract({ ...token, functionName })));
  price = p;
  let mine = 0n, wrongChain = false;
  if (account) {
    mine = await pub.readContract({ ...token, functionName: "mintedBy", args: [account] });
    try { wrongChain = (await wallet.getChainId()) !== chain.id; } catch { wrongChain = false; }
  }
  left = MAX_PER_WALLET - mine;
  return {
    supply: Number(supply), max: Number(MAX_SUPPLY), perWallet: Number(MAX_PER_WALLET), priceText: formatEther(p), locked,
    open: locked && supply < MAX_SUPPLY, account, mine: Number(mine), left: Number(left), wrongChain,
  };
}

/** The token numbers the next two mints would receive right now; empty if fewer than two remain. */
export async function nextIds() {
  try { return (await pub.readContract({ ...token, functionName: "nextIds", args: [2n] })).map(Number); } catch { return []; }
}

/** Holder of a token, or null when the contract says it does not exist yet. Other failures throw. */
export async function ownerOf(id) {
  try {
    return await pub.readContract({ ...token, functionName: "ownerOf", args: [BigInt(id)] });
  } catch (e) {
    const reverted = typeof e?.walk === "function" && e.walk((x) => x?.name === "ContractFunctionRevertedError");
    if (reverted && reverted.name === "ContractFunctionRevertedError") return null;
    throw e;
  }
}

/** Ask the browser wallet for an address. `onChange` runs when the wallet's account or network changes. */
export async function connect(onChange) {
  if (!window.ethereum) throw new Error("No wallet was found in this browser.");
  wallet = createWalletClient({ chain, transport: custom(window.ethereum) });
  [account] = await wallet.requestAddresses();
  if (window.ethereum.on && onChange) {
    window.ethereum.on("accountsChanged", (a) => { account = a[0] || null; onChange(); });
    window.ethereum.on("chainChanged", () => onChange());
  }
  return readState();
}

/** Mint `qty` (1 or 2). Returns the token numbers received. `say` reports progress. */
export async function mint(qty, say) {
  if (!wallet || !account) throw new Error("Connect a wallet first.");
  const n = BigInt(qty);
  if (n < 1n || n > left) throw new Error(`This wallet can mint ${left} more.`);
  if ((await wallet.getChainId()) !== chain.id) {
    say(`Asking your wallet to switch to ${chain.name}\u2026`);
    try { await wallet.switchChain({ id: chain.id }); } catch { await wallet.addChain({ chain }); }
    if ((await wallet.getChainId()) !== chain.id) throw new Error(`Your wallet is not on ${chain.name}.`);
  }
  say("Confirm the transaction in your wallet.");
  const hash = await wallet.writeContract({ ...token, functionName: "mint", args: [n], value: price * n, account });
  say(`Submitted. Waiting for confirmation: ${hash}`);
  const receipt = await pub.waitForTransactionReceipt({ hash });
  if (receipt.status !== "success") throw new Error("The transaction reverted.");
  return parseEventLogs({ abi, logs: receipt.logs, eventName: "Transfer" }).map((l) => Number(l.args.tokenId));
}
