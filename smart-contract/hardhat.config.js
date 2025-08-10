require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();
require("@nomicfoundation/hardhat-ethers");
require("@nomicfoundation/hardhat-verify");

const PRIVATE_KEY = process.env.PRIVATE_KEY;

module.exports = {
  solidity: "0.8.28",
  networks: {
    basecamp: {
      url: process.env.URL_BASECAMP || "https://rpc-campnetwork.xyz",
      chainId: 123420001114,
      accounts: PRIVATE_KEY ? [PRIVATE_KEY] : [],
    },
  },
  etherscan: {
    customChains: [
      {
        network: "basecamp",
        chainId: 123420001114,
        urls: {
          apiURL: "https://basecamp.cloud.blockscout.com/api", // Blockscout API
          browserURL: "https://basecamp.cloud.blockscout.com/", // Explorer web
        },
      },
    ],
    // Blockscout không cần API key thật, chỉ cần placeholder
    apiKey: {
      basecamp: "abc",
    },
  },
};
