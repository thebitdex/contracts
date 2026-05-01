import pkg from "hardhat";
const { ethers } = pkg;

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with the account:", deployer.address);

  // Official Hemi USDC Address
  const usdcAddress = "0xad11a8beb98bbf61dbb1aa0f6d6f2ecd87b35afa";
  console.log("Using official USDC at:", usdcAddress);

  // Hemi Bitcoin Kit (hBK) Address
  // Testnet: 0xeC9fa5daC1118963933e1A675a4EEA0009b7f215
  // Mainnet: 0x7007dd1C09527B92AEcd8Ae6570B73d09E0B8F12
  const hbkAddress = "0x7007dd1C09527B92AEcd8Ae6570B73d09E0B8F12";

  // Deploy BitDEX
  const BitDEX = await ethers.getContractFactory("BitDEX");
  const bitdex = await BitDEX.deploy(hbkAddress, usdcAddress);
  await bitdex.waitForDeployment();
  const bitdexAddress = await bitdex.getAddress();
  console.log("BitDEX deployed to:", bitdexAddress);

  console.log("\nSummary:");
  console.log("BitDEX:", bitdexAddress);
  console.log("mUSDC:", usdcAddress);
  console.log("hBK:", hbkAddress);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
