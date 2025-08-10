// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

/**
 * @title ContentRegistry
 * @notice A registry for storing content metadata (metadataURI, license, attribution) and facilitating NFT minting.
 * @dev This contract allows creators to register content and optionally mint it as an NFT via the AIContentNFT contract.
 *      The contract owner can set the NFT contract address.
 */
import "@openzeppelin/contracts/access/Ownable.sol";

// Interface for interacting with the AIContentNFT contract
interface IAIContentNFT {
    /**
     * @notice Mints a new NFT to the specified address with token URI and royalty information.
     * @param to The recipient address of the NFT.
     * @param tokenURI_ The URI for the NFT metadata (calldata for gas efficiency).
     * @param royaltyReceiver The address to receive royalties.
     * @param royaltyBps The royalty percentage in basis points.
     * @return The minted token ID.
     */
    function mintTo(address to, string memory tokenURI_, address royaltyReceiver, uint96 royaltyBps) external returns (uint256);
}

contract ContentRegistry is Ownable {
    // Tracks the next available content ID
    uint256 private _nextContentId = 1;

    // Struct to store content metadata
    struct Content {
        uint256 contentId;      // Unique content identifier
        address creator;        // Address of the content creator
        string metadataURI;     // URI for content metadata (e.g., IPFS link)
        string license;         // License associated with the content
        uint256 timestamp;      // Timestamp of content registration
        bool minted;            // Indicates if the content has been minted as an NFT
        uint256 tokenId;        // Token ID of the minted NFT (0 if not minted)
    }

    // Mapping from content ID to content metadata
    mapping(uint256 => Content) public contents;
    
    // Mapping from creator address to array of their content IDs
    mapping(address => uint256[]) public creatorContents;
    
    // Address of the AIContentNFT contract
    address public nftContract;

    // Event emitted when content is registered
    event ContentRegistered(
        uint256 indexed contentId,
        address indexed creator,
        string metadataURI,
        string license,
        uint256 timestamp
    );

    // Event emitted when content is minted as an NFT
    event ContentMinted(
        uint256 indexed contentId,
        uint256 indexed tokenId,
        address indexed to,
        uint96 royaltyBps,
        uint256 timestamp
    );

    // Event emitted when the NFT contract address is updated
    event NFTContractUpdated(address indexed oldAddr, address indexed newAddr);

    // Modifier to ensure the NFT contract address is set
    modifier nftConfigured() {
        require(nftContract != address(0), "NFT contract not set");
        _;
    }

    /**
     * @notice Initializes the contract, setting the deployer as the owner.
     * @dev Inherits from OpenZeppelin's Ownable, assigning msg.sender as the initial owner.
     */
    constructor() Ownable(msg.sender) {}

    /**
     * @notice Sets the address of the AIContentNFT contract.
     * @dev Only callable by the contract owner. Emits NFTContractUpdated event.
     * @param _nft The new NFT contract address.
     */
    function setNFTContract(address _nft) external onlyOwner {
        address old = nftContract;
        nftContract = _nft;
        emit NFTContractUpdated(old, _nft);
    }

    /**
     * @notice Registers content metadata with a given URI and license.
     * @dev Stores content metadata and associates it with the creator. Emits ContentRegistered event.
     * @param metadataURI The URI for content metadata (e.g., IPFS link).
     * @param license The license associated with the content.
     * @return The registered content ID.
     */
    function registerContent(string calldata metadataURI, string calldata license) external returns (uint256) {
        uint256 cid = _nextContentId;
        _nextContentId++;

        contents[cid] = Content({
            contentId: cid,
            creator: msg.sender,
            metadataURI: metadataURI,
            license: license,
            timestamp: block.timestamp,
            minted: false,
            tokenId: 0
        });

        creatorContents[msg.sender].push(cid);

        emit ContentRegistered(cid, msg.sender, metadataURI, license, block.timestamp);
        return cid;
    }

    /**
     * @notice Mints a registered content as an NFT.
     * @dev Only callable by the content creator or contract owner. Requires nftContract to be set and the contract to have MINTER_ROLE on the NFT contract.
     *      Emits ContentMinted event.
     * @param contentId The ID of the content to mint.
     * @param royaltyBps The royalty percentage in basis points.
     * @return The minted token ID.
     */
    function mintContentAsNFT(uint256 contentId, uint96 royaltyBps) external nftConfigured returns (uint256) {
        Content storage c = contents[contentId];
        require(c.contentId != 0, "Invalid content");
        require(!c.minted, "Already minted");
        require(msg.sender == c.creator || msg.sender == owner(), "Not permitted");

        uint256 tokenId = IAIContentNFT(nftContract).mintTo(c.creator, c.metadataURI, c.creator, royaltyBps);

        c.minted = true;
        c.tokenId = tokenId;

        emit ContentMinted(contentId, tokenId, c.creator, royaltyBps, block.timestamp);
        return tokenId;
    }

    /**
     * @notice Retrieves the list of content IDs created by a specific address.
     * @param creator The address of the creator.
     * @return An array of content IDs associated with the creator.
     */
    function getCreatorContentIds(address creator) external view returns (uint256[] memory) {
        return creatorContents[creator];
    }

    /**
     * @notice Retrieves the metadata for a specific content ID.
     * @param contentId The ID of the content.
     * @return The Content struct containing metadata.
     */
    function getContent(uint256 contentId) external view returns (Content memory) {
        return contents[contentId];
    }
}