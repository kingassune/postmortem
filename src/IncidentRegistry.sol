// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {Incident} from "./Types.sol";

/// @title IncidentRegistry
/// @notice The 256 incident records the collection is drawn from. Append-only
/// while seeding, permanently read-only after `lock()`. There is no way to
/// edit or remove a record: a mistake before lock means a redeploy.
contract IncidentRegistry is Ownable {
    uint256 public constant COUNT = 256;

    Incident[] private _incidents;
    mapping(bytes32 => bool) private _seen;
    bool public locked;

    event IncidentSeeded(
        uint256 indexed id,
        bytes32 indexed txHash,
        uint16 year,
        uint8 vulnClass,
        uint8 lossTier,
        uint32 chainId,
        string label
    );
    event Locked();

    error RegistryLocked();
    error TooMany();
    error NotFull();
    error BadRecord(uint256 id);
    error UnknownIncident(uint256 id);

    constructor(address owner_) Ownable(owner_) {}

    /// @notice Append records. Called in several batches until all 256 are stored.
    function seed(Incident[] calldata batch) external onlyOwner {
        if (locked) revert RegistryLocked();
        uint256 n = _incidents.length;
        if (n + batch.length > COUNT) revert TooMany();
        for (uint256 i; i < batch.length; ++i) {
            Incident calldata inc = batch[i];
            uint256 id = n + i;
            if (
                inc.txHash == bytes32(0) || _seen[inc.txHash] || inc.year < 2009 || inc.year > 2100 || inc.vulnClass > 7
                    || inc.lossTier < 1 || inc.lossTier > 5 || !_plain(inc.label)
            ) revert BadRecord(id);
            _seen[inc.txHash] = true;
            _incidents.push(inc);
            emit IncidentSeeded(id, inc.txHash, inc.year, inc.vulnClass, inc.lossTier, inc.chainId, inc.label);
        }
    }

    /// @notice Freeze the dataset for good. Requires all 256 records.
    function lock() external onlyOwner {
        if (locked) revert RegistryLocked();
        if (_incidents.length != COUNT) revert NotFull();
        locked = true;
        emit Locked();
    }

    function count() external view returns (uint256) {
        return _incidents.length;
    }

    function get(uint256 id) external view returns (Incident memory) {
        if (id >= _incidents.length) revert UnknownIncident(id);
        return _incidents[id];
    }

    /// @dev 1..64 printable ASCII characters that need no escaping in JSON or XML.
    function _plain(string calldata s) private pure returns (bool) {
        bytes calldata b = bytes(s);
        if (b.length == 0 || b.length > 64) return false;
        for (uint256 i; i < b.length; ++i) {
            bytes1 c = b[i];
            if (c < 0x20 || c > 0x7e || c == '"' || c == "\\" || c == "<" || c == ">" || c == "&") return false;
        }
        return true;
    }
}
