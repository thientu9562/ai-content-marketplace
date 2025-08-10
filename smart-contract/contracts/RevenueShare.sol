// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

/**
 * @title RevenueShare
 * @notice A contract for managing revenue splits for NFTs, distributing ETH to recipients based on basis points (bps).
 * @dev Allows the contract owner to set custom revenue splits for specific NFTs (nft address + tokenId).
 *      Distributes received ETH according to the split, with the remainder sent to the seller.
 *      Basis points sum must not exceed 10,000 (100%). Includes an emergency withdraw function and a receive function for direct ETH transfers.
 *      Inherits from OpenZeppelin's Ownable for access control.
 */
import "@openzeppelin/contracts/access/Ownable.sol";

contract RevenueShare is Ownable {
    // Struct to store revenue split details for an NFT
    struct Split {
        address[] recipients; // Array of addresses to receive revenue shares
        uint96[] bps;        // Basis points per recipient (sum <= 10,000, where 10,000 = 100%)
        bool exists;         // Indicates if the split is defined
    }

    // Mapping from NFT contract address to token ID to revenue split
    mapping(address => mapping(uint256 => Split)) public splits;

    // Event emitted when a revenue split is set for an NFT
    event SplitSet(
        address indexed nft,
        uint256 indexed tokenId,
        address[] recipients,
        uint96[] bps
    );

    // Event emitted when ETH is distributed for an NFT
    event Distributed(
        address indexed nft,
        uint256 indexed tokenId,
        uint256 amount,
        address indexed seller
    );

    // Event emitted when funds are withdrawn by the owner
    event Withdrawn(address indexed to, uint256 amount);

    /**
     * @notice Initializes the contract, setting the deployer as the owner.
     * @dev Inherits from OpenZeppelin's Ownable, assigning msg.sender as the initial owner.
     */
    constructor() Ownable(msg.sender) {}

    /**
     * @notice Sets the revenue split for a specific NFT (contract address and token ID).
     * @dev Only callable by the contract owner. Ensures the sum of basis points does not exceed 10,000.
     *      Emits a SplitSet event upon success.
     * @param nft The NFT contract address.
     * @param tokenId The token ID of the NFT.
     * @param recipients Array of addresses to receive revenue shares.
     * @param bps Array of basis points for each recipient (sum <= 10,000).
     */
    function setSplit(
        address nft,
        uint256 tokenId,
        address[] calldata recipients,
        uint96[] calldata bps
    ) external onlyOwner {
        require(recipients.length == bps.length, "Len mismatch");
        uint256 sum = 0;
        for (uint256 i = 0; i < bps.length; i++) {
            sum += bps[i];
        }
        require(sum <= 10000, "bps sum > 10000");

        Split storage s = splits[nft][tokenId];
        s.recipients = recipients;
        s.bps = bps;
        s.exists = true;

        emit SplitSet(nft, tokenId, recipients, bps);
    }

    /**
     * @notice Distributes received ETH to recipients based on the defined split for an NFT.
     * @dev If no split exists, sends all ETH to the seller. Otherwise, distributes shares to recipients
     *      and sends the remainder to the seller. Requires non-zero ETH to be sent with the transaction.
     *      Emits a Distributed event upon success.
     * @param nft The NFT contract address.
     * @param tokenId The token ID of the NFT.
     * @param seller The address to receive the remaining ETH after distribution.
     */
    function distribute(
        address nft,
        uint256 tokenId,
        address payable seller
    ) external payable {
        uint256 amount = msg.value;
        require(amount > 0, "No funds");

        Split storage s = splits[nft][tokenId];
        if (!s.exists) {
            // No split defined, send all funds to the seller
            (bool sent, ) = seller.call{value: amount}("");
            require(sent, "Transfer failed");
            emit Distributed(nft, tokenId, amount, seller);
            return;
        }

        uint256 distributed = 0;
        for (uint256 i = 0; i < s.recipients.length; i++) {
            uint256 share = (amount * uint256(s.bps[i])) / 10000;
            if (share > 0) {
                (bool ok, ) = payable(s.recipients[i]).call{value: share}("");
                require(ok, "Recipient transfer failed");
                distributed += share;
            }
        }

        uint256 remainder = amount - distributed;
        if (remainder > 0) {
            (bool ok, ) = seller.call{value: remainder}("");
            require(ok, "Seller transfer failed");
        }

        emit Distributed(nft, tokenId, amount, seller);
    }

    /**
     * @notice Withdraws a specified amount of ETH from the contract to a given address.
     * @dev Only callable by the contract owner for emergency or administrative purposes.
     *      Emits a Withdrawn event upon success.
     * @param to The address to receive the withdrawn ETH.
     * @param amount The amount of ETH to withdraw.
     */
    function withdraw(address to, uint256 amount) external onlyOwner {
        require(amount <= address(this).balance, "Insufficient balance");
        (bool sent, ) = payable(to).call{value: amount}("");
        require(sent, "Withdraw failed");
        emit Withdrawn(to, amount);
    }

    /**
     * @notice Allows the contract to receive ETH directly.
     * @dev Enables the contract to accept ETH transfers without calling a specific function.
     */
    receive() external payable {}
}