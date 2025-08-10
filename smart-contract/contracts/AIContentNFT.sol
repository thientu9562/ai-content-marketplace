// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/token/common/ERC2981.sol";

/**
 * @title AIContentNFT
 * @notice A contract for creating and managing ERC721 NFTs with URI storage, royalty support, and role-based access control.
 * @dev Inherits from OpenZeppelin's ERC721, ERC721URIStorage, ERC2981, and AccessControl contracts.
 *      Uses MINTER_ROLE for minting permissions and DEFAULT_ADMIN_ROLE for administrative actions.
 */
contract AIContentNFT is ERC721, ERC721URIStorage, ERC2981, AccessControl {
    // Role identifier for minter role
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    
    // Tracks the next available token ID
    uint256 private _nextTokenId = 1;

    // Events for tracking significant actions
    event NFTMinted(uint256 indexed tokenId, address indexed to, string tokenURI, address royaltyReceiver, uint96 royaltyBps);
    event DefaultRoyaltySet(address indexed receiver, uint96 feeNumerator);
    event DefaultRoyaltyDeleted();

    /**
     * @notice Initializes the NFT contract with a name and symbol.
     * @dev Grants DEFAULT_ADMIN_ROLE to the contract deployer for administrative control.
     * @param name_ The name of the NFT collection.
     * @param symbol_ The symbol of the NFT collection.
     */
    constructor(string memory name_, string memory symbol_) 
        ERC721(name_, symbol_) 
    {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
    }

    /**
     * @notice Mints a new NFT to the specified address with token URI and optional royalty information.
     * @dev Only callable by accounts with MINTER_ROLE. Uses unchecked increment for gas efficiency.
     *      Emits NFTMinted event upon successful minting.
     * @param to The address to receive the minted NFT.
     * @param tokenURI_ The URI for the NFT metadata (calldata for gas efficiency).
     * @param royaltyReceiver The address to receive royalties (zero address for no royalties).
     * @param royaltyBps The royalty percentage in basis points (e.g., 100 = 1%).
     * @return The minted token ID.
     */
    function mintTo(
        address to,
        string calldata tokenURI_,
        address royaltyReceiver,
        uint96 royaltyBps
    ) 
        external 
        onlyRole(MINTER_ROLE)
        returns (uint256)
    {
        uint256 tid = _nextTokenId;
        unchecked { _nextTokenId = tid + 1; }

        _safeMint(to, tid);
        _setTokenURI(tid, tokenURI_);

        if (royaltyReceiver != address(0) && royaltyBps > 0) {
            _setTokenRoyalty(tid, royaltyReceiver, royaltyBps);
        }

        emit NFTMinted(tid, to, tokenURI_, royaltyReceiver, royaltyBps);
        return tid;
    }

    /**
     * @notice Sets default royalty information for all tokens in the contract.
     * @dev Only callable by accounts with DEFAULT_ADMIN_ROLE. Uses ERC2981 standard for royalties.
     *      Emits DefaultRoyaltySet event.
     * @param receiver The address to receive royalties.
     * @param feeNumerator The royalty fee numerator (e.g., 100 = 1% royalty).
     */
    function setDefaultRoyalty(
        address receiver,
        uint96 feeNumerator
    ) 
        external 
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        _setDefaultRoyalty(receiver, feeNumerator);
        emit DefaultRoyaltySet(receiver, feeNumerator);
    }

    /**
     * @notice Deletes default royalty information for the contract.
     * @dev Only callable by accounts with DEFAULT_ADMIN_ROLE. Resets royalty settings.
     *      Emits DefaultRoyaltyDeleted event.
     */
    function deleteDefaultRoyalty() 
        external 
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        _deleteDefaultRoyalty();
        emit DefaultRoyaltyDeleted();
    }

    /**
     * @notice Checks if the contract supports a given interface.
     * @dev Overrides supportsInterface from ERC721, ERC721URIStorage, ERC2981, and AccessControl.
     * @param interfaceId The interface ID to check.
     * @return True if the interface is supported, false otherwise.
     */
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC721URIStorage, ERC2981, AccessControl)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }

    /**
     * @notice Retrieves the token URI for a given token ID.
     * @dev Overrides tokenURI from ERC721 and ERC721URIStorage.
     * @param tokenId The ID of the token.
     * @return The token URI string.
     */
    function tokenURI(uint256 tokenId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (string memory)
    {
        return super.tokenURI(tokenId);
    }
}