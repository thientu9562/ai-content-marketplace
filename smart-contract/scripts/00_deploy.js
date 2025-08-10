const hre = require("hardhat");

async function main() {
  const [deployer] = await hre.ethers.getSigners();
  console.log("Deploying with:", deployer.address);

  // 1) Deploy AIContentNFT
  const AIContentNFT = await hre.ethers.getContractFactory("AIContentNFT");
  const nft = await AIContentNFT.deploy("AI Content NFT", "AIC");
  await nft.waitForDeployment();
  const nftAddress = await nft.getAddress();
  console.log("AIContentNFT deployed at:", nftAddress);

  // Verify AIContentNFT
  await hre.run("verify:verify", {
    address: nftAddress,
    constructorArguments: ["AI Content NFT", "AIC"],
  });

  // 2) Deploy ContentRegistry
  const ContentRegistry = await hre.ethers.getContractFactory("ContentRegistry");
  const registry = await ContentRegistry.deploy();
  await registry.waitForDeployment();
  const registryAddress = await registry.getAddress();
  console.log("ContentRegistry deployed at:", registryAddress);

  await hre.run("verify:verify", {
    address: registryAddress,
    constructorArguments: [],
  });

  // 3) Grant MINTER_ROLE of NFT to registry
  const MINTER_ROLE = await nft.MINTER_ROLE();
  const grantTx = await nft.grantRole(MINTER_ROLE, registryAddress);
  await grantTx.wait();
  console.log("Granted MINTER_ROLE to registry");

  // 4) Set nftContract in registry
  const setTx = await registry.setNFTContract(nftAddress);
  await setTx.wait();
  console.log("Registry configured with NFT address");

  // 5) Deploy LicenseRegistry
  const LicenseRegistry = await hre.ethers.getContractFactory("LicenseRegistry");
  const lic = await LicenseRegistry.deploy();
  await lic.waitForDeployment();
  const licAddress = await lic.getAddress();
  console.log("LicenseRegistry deployed at:", licAddress);

  await hre.run("verify:verify", {
    address: licAddress,
    constructorArguments: [],
  });

  // 6) Deploy RevenueShare
  const RevenueShare = await hre.ethers.getContractFactory("RevenueShare");
  const rs = await RevenueShare.deploy();
  await rs.waitForDeployment();
  const rsAddress = await rs.getAddress();
  console.log("RevenueShare deployed at:", rsAddress);

  await hre.run("verify:verify", {
    address: rsAddress,
    constructorArguments: [],
  });

  // 7) Deploy Marketplace
  const Marketplace = await hre.ethers.getContractFactory("Marketplace");
  const mkt = await Marketplace.deploy();
  await mkt.waitForDeployment();
  const mktAddress = await mkt.getAddress();
  console.log("Marketplace deployed at:", mktAddress);

  await hre.run("verify:verify", {
    address: mktAddress,
    constructorArguments: [],
  });

  // 8) Configure Marketplace revenueShare
  const setRS = await mkt.setRevenueShare(mktAddress);
  await setRS.wait();
  console.log("Marketplace configured with RevenueShare");

  console.log("Deployment + Verification complete.");
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
