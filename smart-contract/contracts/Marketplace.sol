// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

/*
 Marketplace.sol
 - List / Delist / Buy NFT (ETH)
 - Supports ERC2981 royalty standard; pays royalty receiver first
 - Optionally uses RevenueShare contract to split seller proceeds
*/

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/interfaces/IERC2981.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

interface IRevenueShare {
    function distribute(
        address nft,
        uint256 tokenId,
        address payable seller
    ) external payable;
}

/**
 * @title Marketplace
 * @notice A simple NFT marketplace to list, delist, and buy NFTs using ETH.
 * Supports ERC2981 royalty standard and optional RevenueShare contract for splitting seller proceeds.
 */
contract Marketplace is ReentrancyGuard, Ownable {

    /// @notice Listing details including seller and price in wei
    struct Listing {
        address seller;
        uint256 price; // in wei
    }

    /// @notice Mapping NFT contract => tokenId => Listing info
    mapping(address => mapping(uint256 => Listing)) public listings;

    /// @notice Optional revenue share contract to split seller proceeds
    IRevenueShare public revenueShare;

    /// @notice Emitted when an NFT is listed
    event Listed(
        address indexed nft,
        uint256 indexed tokenId,
        address indexed seller,
        uint256 price
    );

    /// @notice Emitted when an NFT is delisted
    event Delisted(
        address indexed nft,
        uint256 indexed tokenId
    );

    /// @notice Emitted when an NFT is purchased
    event Purchased(
        address indexed nft,
        uint256 indexed tokenId,
        address indexed buyer,
        uint256 price
    );

    /**
     * @notice Constructor initializes Ownable with deployer as owner
     */
    constructor() Ownable(msg.sender) {}

    /**
     * @notice Set RevenueShare contract address
     * @param _revenueShare Address of the RevenueShare contract
     */
    function setRevenueShare(address _revenueShare) external onlyOwner {
        revenueShare = IRevenueShare(_revenueShare);
    }

    /**
     * @notice List an NFT for sale.
     * @dev Seller must be owner and approve marketplace to transfer NFT.
     * @param nft NFT contract address
     * @param tokenId NFT token ID
     * @param price Sale price in wei, must be > 0
     */
    function listItem(address nft, uint256 tokenId, uint256 price) external {
        require(price > 0, "Price must be > 0");
        IERC721 erc = IERC721(nft);
        require(erc.ownerOf(tokenId) == msg.sender, "Not owner");
        listings[nft][tokenId] = Listing(msg.sender, price);
        emit Listed(nft, tokenId, msg.sender, price);
    }

    /**
     * @notice Delist an NFT previously listed for sale.
     * @param nft NFT contract address
     * @param tokenId NFT token ID
     */
    function delistItem(address nft, uint256 tokenId) external {
        Listing memory l = listings[nft][tokenId];
        require(l.seller == msg.sender, "Not seller");
        delete listings[nft][tokenId];
        emit Delisted(nft, tokenId);
    }

    /**
     * @notice Buy a listed NFT by sending ETH equal to the listing price.
     * @dev Handles ERC2981 royalties and optional revenue sharing.
     * @param nft NFT contract address
     * @param tokenId NFT token ID
     */
    function buyItem(address nft, uint256 tokenId) external payable nonReentrant {
        Listing memory l = listings[nft][tokenId];
        require(l.price > 0, "Not listed");
        require(msg.value == l.price, "Incorrect ETH amount");

        address seller = l.seller;
        address buyer = msg.sender;
        uint256 salePrice = msg.value;

        // Remove listing to prevent reentrancy issues
        delete listings[nft][tokenId];

        // Calculate royalty payment if supported
        uint256 royaltyAmount = 0;
        address royaltyReceiver = address(0);
        if (supportsERC2981(nft)) {
            try IERC2981(nft).royaltyInfo(tokenId, salePrice) returns (
                address receiver,
                uint256 amount
            ) {
                royaltyReceiver = receiver;
                royaltyAmount = amount;
                if (royaltyAmount > salePrice) {
                    royaltyAmount = salePrice;
                }
            } catch {
                royaltyAmount = 0;
                royaltyReceiver = address(0);
            }
        }

        // Pay royalty to receiver if applicable
        if (royaltyAmount > 0 && royaltyReceiver != address(0)) {
            (bool rOk, ) = payable(royaltyReceiver).call{value: royaltyAmount}("");
            require(rOk, "Royalty transfer failed");
        }

        // Calculate remainder to send to seller or revenueShare
        uint256 remainder = salePrice - royaltyAmount;

        if (address(revenueShare) != address(0)) {
            // Forward remainder to revenueShare contract for distribution
            IRevenueShare(address(revenueShare)).distribute{value: remainder}(
                nft,
                tokenId,
                payable(seller)
            );
        } else {
            // Send remainder directly to seller
            (bool sOk, ) = payable(seller).call{value: remainder}("");
            require(sOk, "Seller transfer failed");
        }

        // Transfer NFT ownership to buyer
        IERC721(nft).safeTransferFrom(seller, buyer, tokenId);

        emit Purchased(nft, tokenId, buyer, salePrice);
    }

    /**
     * @notice Checks if the NFT contract supports ERC2981 royalty interface
     * @param nft NFT contract address
     * @return bool true if supports ERC2981, false otherwise
     */
    function supportsERC2981(address nft) internal view returns (bool) {
        try IERC2981(nft).royaltyInfo(0, 0) returns (address, uint256) {
            return true;
        } catch {
            return false;
        }
    }
}
