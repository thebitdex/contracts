import pkg from "hardhat";
const { ethers } = pkg;

async function main() {
  const [signer] = await ethers.getSigners();
  console.log("Debugging with account:", signer.address);

  const BITDEX_ADDRESS = "0x3a9d07B19af0Fd1F301B55DD27317C412AEADD25";
  const USDC_ADDRESS = "0xad11a8beb98bbf61dbb1aa0f6d6f2ecd87b35afa";

  const usdc = await ethers.getContractAt([
    "function balanceOf(address account) external view returns (uint256)",
    "function allowance(address owner, address spender) external view returns (uint256)",
    "function approve(address spender, uint256 amount) external returns (bool)",
    "function decimals() external view returns (uint8)"
  ], USDC_ADDRESS);

  const bitdex = await ethers.getContractAt([
    "function createIntent(uint256 _usdcAmount, uint256 _requiredBtc, string memory _makerBtcAddress, uint256 _duration) external returns (bytes32)"
  ], BITDEX_ADDRESS);

  // 1. Check Decimals & Balance
  const decimals = await usdc.decimals();
  const balance = await usdc.balanceOf(signer.address);
  console.log(`USDC Decimals: ${decimals}`);
  console.log(`USDC Balance: ${ethers.formatUnits(balance, decimals)} USDC (${balance.toString()} base units)`);

  const testAmount = ethers.parseUnits("0.01", decimals);
  if (balance < testAmount) {
    console.error("ERROR: Insufficient USDC balance for 0.01 USDC test.");
    return;
  }

  // 2. Approve 0.01 USDC
  console.log(`Approving 0.01 USDC for BitDEX...`);
  const approveTx = await usdc.approve(BITDEX_ADDRESS, testAmount);
  console.log("Approval Hash:", approveTx.hash);
  await approveTx.wait();
  console.log("Approval confirmed.");

  // 3. Verify Allowance
  const allowance = await usdc.allowance(signer.address, BITDEX_ADDRESS);
  console.log(`Current Allowance: ${ethers.formatUnits(allowance, decimals)} USDC`);

  // 4. Call createIntent
  // params: 0.01 USDC, 1000 sats, dummy btc addr, 1 hour duration
  console.log("Calling createIntent...");
  try {
    const createTx = await bitdex.createIntent(
      testAmount,
      1000, 
      "bc1qtestaddress", 
      3600,
      { gasLimit: 500000 } // Explicit gas limit for safety
    );
    console.log("createIntent Hash:", createTx.hash);
    const receipt = await createTx.wait();
    console.log("createIntent confirmed in block:", receipt.blockNumber);
  } catch (error) {
    console.error("createIntent FAILED:");
    if (error.data) console.error("Error Data:", error.data);
    console.error(error);
  }
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
