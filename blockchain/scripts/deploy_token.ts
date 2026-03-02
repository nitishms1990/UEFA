import hre from "hardhat";
import * as dotenv from "dotenv";

dotenv.config();

async function main() {
  const { ethers, artifacts, network } = hre;
  const deployer = (await ethers.getSigners())[0];
  if (!deployer) {
    throw new Error("No deployer account configured. Check your private key env var.");
  }

  console.log(`Deploying UEFA Fan Token (UFT) with signer: ${deployer.address}`);
  console.log(`Network: ${network.name}`);

  const initialSupply = ethers.parseUnits("1000000", 18); // 1,000,000 UFT with 18 decimals
  const TokenFactory = await ethers.getContractFactory("UefaFanToken");
  const token = await TokenFactory.deploy(initialSupply);
  await token.waitForDeployment();

  const address = await token.getAddress();
  console.log("\n✅ Deployment complete!");
  console.log(`Token Address: ${address}`);

  const artifact = await artifacts.readArtifact("UefaFanToken");
  console.log("\nABI JSON:\n" + JSON.stringify(artifact.abi, null, 2));
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
