// Deploy DigPay contracts to BSC TESTNET (chain 97) only.
// Refuses any other chain. Testnet tokens have no value; DIGP is not sold.
// Usage: DEPLOYER_PRIVATE_KEY=0x... node scripts/deploy-testnet.js
// Requires: npm install solc@0.8.26 ethers@6
const fs = require("fs");
const path = require("path");
const solc = require("solc");
const { ethers } = require("ethers");

const RPC = "https://bsc-testnet-dataseed.bnbchain.org";

function compile(file) {
  const source = fs.readFileSync(path.join(__dirname, "..", "contracts", file), "utf8");
  const input = {
    language: "Solidity",
    sources: { [file]: { content: source } },
    settings: { optimizer: { enabled: true, runs: 200 }, outputSelection: { "*": { "*": ["abi", "evm.bytecode.object"] } } },
  };
  const out = JSON.parse(solc.compile(JSON.stringify(input)));
  const errors = (out.errors || []).filter((e) => e.severity === "error");
  if (errors.length) throw new Error(errors.map((e) => e.formattedMessage).join("\n"));
  const name = file.replace(".sol", "");
  return { abi: out.contracts[file][name].abi, bytecode: "0x" + out.contracts[file][name].evm.bytecode.object };
}

async function main() {
  if (!process.env.DEPLOYER_PRIVATE_KEY) throw new Error("DEPLOYER_PRIVATE_KEY not set");
  const provider = new ethers.JsonRpcProvider(RPC);
  const net = await provider.getNetwork();
  if (net.chainId !== 97n) throw new Error("Refusing: chainId " + net.chainId + " is not BSC testnet (97)");
  const wallet = new ethers.Wallet(process.env.DEPLOYER_PRIVATE_KEY, provider);
  const balance = await provider.getBalance(wallet.address);
  console.log("Deployer:", wallet.address, "balance:", ethers.formatEther(balance), "tBNB");
  if (balance === 0n) throw new Error("Deployer has 0 tBNB — fund it from a BSC testnet faucet first");

  const digpC = compile("DIGP.sol");
  const vestC = compile("LinearVesting.sol");
  const lockC = compile("LPLock.sol");

  // Vesting needs the token address; token needs vesting addresses.
  // Predict DIGP address: deployer nonce + 2 (after two vesting deploys).
  const nonce = await provider.getTransactionCount(wallet.address);
  const digpAddr = ethers.getCreateAddress({ from: wallet.address, nonce: nonce + 2 });
  const now = Math.floor(Date.now() / 1000);
  const YEAR = 365 * 24 * 3600;

  const vestFactory = new ethers.ContractFactory(vestC.abi, vestC.bytecode, wallet);
  const marketingVesting = await vestFactory.deploy(digpAddr, wallet.address, now, YEAR);
  await marketingVesting.waitForDeployment();
  const teamVesting = await vestFactory.deploy(digpAddr, wallet.address, now, YEAR);
  await teamVesting.waitForDeployment();

  const digpFactory = new ethers.ContractFactory(digpC.abi, digpC.bytecode, wallet);
  // Testnet allocation wallets = deployer (testnet only, no value).
  const digp = await digpFactory.deploy(
    wallet.address, wallet.address, wallet.address,
    await marketingVesting.getAddress(), await teamVesting.getAddress(), wallet.address
  );
  await digp.waitForDeployment();
  if ((await digp.getAddress()) !== digpAddr) throw new Error("DIGP address mismatch vs prediction");

  const lockFactory = new ethers.ContractFactory(lockC.abi, lockC.bytecode, wallet);
  const lpLock = await lockFactory.deploy(digpAddr, wallet.address, now + 2 * YEAR);
  await lpLock.waitForDeployment();

  const result = {
    network: "BSC testnet",
    chainId: 97,
    deployer: wallet.address,
    deployedAt: new Date().toISOString(),
    contracts: {
      DIGP: await digp.getAddress(),
      MarketingVesting: await marketingVesting.getAddress(),
      TeamVesting: await teamVesting.getAddress(),
      LPLock: await lpLock.getAddress(),
    },
    note: "Testnet only. Testnet DIGP has no monetary value and is not for sale. Mainnet deployment pending independent audit.",
  };
  const outPath = path.join(__dirname, "..", "deployments", "testnet.json");
  fs.writeFileSync(outPath, JSON.stringify(result, null, 2));
  console.log(JSON.stringify(result, null, 2));
}

main().catch((e) => { console.error(e.message); process.exit(1); });
