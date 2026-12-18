// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice One historic incident. `txHash` is the public transaction hash the
/// art is drawn from. Nothing here describes how an incident was carried out.
struct Incident {
    bytes32 txHash;
    uint16 year;
    uint8 vulnClass; // 0..7, see Renderer.className
    uint8 lossTier; // 1..5
    uint32 chainId;
    string label;
}

interface IRenderer {
    /// @param edition 0..7
    function render(Incident calldata inc, uint8 edition) external pure returns (string memory svg);

    function className(uint8 vulnClass) external pure returns (string memory);
}
