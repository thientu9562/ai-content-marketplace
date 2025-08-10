// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

/**
 * @title LicenseRegistry
 * @notice A contract for managing a registry of license types, including code, description, and resource URL.
 * @dev Allows the contract owner to add, update, or remove license types. Stores licenses by ID and maps license codes to IDs.
 *      Inherits from OpenZeppelin's Ownable for access control.
 */
import "@openzeppelin/contracts/access/Ownable.sol";

contract LicenseRegistry is Ownable {
    // Struct to store license metadata
    struct License {
        uint256 id;         // Unique license identifier
        string code;        // License code (e.g., "CC-BY-4.0")
        string description; // Description of the license
        string resource;    // Optional URL to the full license text
        bool active;        // Indicates if the license is active
    }

    // Tracks the next available license ID
    uint256 private _nextLicenseId = 1;
    
    // Mapping from license ID to license metadata
    mapping(uint256 => License) public licenses;
    
    // Mapping from license code to license ID
    mapping(string => uint256) public codeToId;

    // Event emitted when a new license is added
    event LicenseAdded(
        uint256 indexed id,
        string code,
        string description,
        string resource
    );

    // Event emitted when a license is updated
    event LicenseUpdated(
        uint256 indexed id,
        string code,
        string description,
        string resource,
        bool active
    );

    // Event emitted when a license is removed
    event LicenseRemoved(uint256 indexed id);

    /**
     * @notice Initializes the contract, setting the deployer as the owner.
     * @dev Inherits from OpenZeppelin's Ownable, assigning msg.sender as the initial owner.
     */
    constructor() Ownable(msg.sender) {}

    /**
     * @notice Adds a new license to the registry.
     * @dev Only callable by the contract owner. Ensures the license code is unique. Emits LicenseAdded event.
     * @param code The license code (e.g., "CC-BY-4.0").
     * @param description The description of the license.
     * @param resource Optional URL to the full license text.
     * @return The ID of the newly added license.
     */
    function addLicense(
        string calldata code,
        string calldata description,
        string calldata resource
    ) external onlyOwner returns (uint256) {
        require(codeToId[code] == 0, "Code exists");
        uint256 id = _nextLicenseId;
        _nextLicenseId++;

        licenses[id] = License({
            id: id,
            code: code,
            description: description,
            resource: resource,
            active: true
        });
        codeToId[code] = id;

        emit LicenseAdded(id, code, description, resource);
        return id;
    }

    /**
     * @notice Updates an existing license in the registry.
     * @dev Only callable by the contract owner. Requires the license ID to exist. Updates the codeToId mapping.
     *      Emits LicenseUpdated event.
     * @param id The ID of the license to update.
     * @param code The new license code.
     * @param description The new license description.
     * @param resource The new optional URL to the license text.
     * @param active The new active status of the license.
     */
    function updateLicense(
        uint256 id,
        string calldata code,
        string calldata description,
        string calldata resource,
        bool active
    ) external onlyOwner {
        require(licenses[id].id != 0, "Not found");
        
        // Update the codeToId mapping
        string memory oldCode = licenses[id].code;
        if (keccak256(bytes(oldCode)) != keccak256(bytes(code))) {
            delete codeToId[oldCode];
            codeToId[code] = id;
        }

        licenses[id].code = code;
        licenses[id].description = description;
        licenses[id].resource = resource;
        licenses[id].active = active;

        emit LicenseUpdated(id, code, description, resource, active);
    }

    /**
     * @notice Removes a license from the registry.
     * @dev Only callable by the contract owner. Requires the license ID to exist. Clears the codeToId mapping.
     *      Emits LicenseRemoved event.
     * @param id The ID of the license to remove.
     */
    function removeLicense(uint256 id) external onlyOwner {
        require(licenses[id].id != 0, "Not found");
        string memory code = licenses[id].code;
        delete codeToId[code];
        delete licenses[id];
        emit LicenseRemoved(id);
    }

    /**
     * @notice Retrieves a license by its code.
     * @dev Requires the license code to exist in the codeToId mapping.
     * @param code The license code to query.
     * @return The License struct containing metadata.
     */
    function getLicenseByCode(string calldata code) external view returns (License memory) {
        uint256 id = codeToId[code];
        require(id != 0, "Not found");
        return licenses[id];
    }
}