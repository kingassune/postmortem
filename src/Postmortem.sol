// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {IERC2981} from "@openzeppelin/contracts/interfaces/IERC2981.sol";
import {IERC165} from "@openzeppelin/contracts/utils/introspection/IERC165.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {Base64} from "@openzeppelin/contracts/utils/Base64.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";
import {Incident, IRenderer} from "./Types.sol";
import {IncidentRegistry} from "./IncidentRegistry.sol";

/// @title Postmortem
/// @notice 2,048 fully on-chain pieces: 256 incidents x 8 editions.
/// `incident = id / 8`, `edition = id % 8`. No proxy, no upgrade path.
/// Before `lock()` the owner can set the renderer and the price and nobody can
/// mint. After `lock()` nothing about art, metadata, supply or price can change.
contract Postmortem is ERC721, IERC2981, Ownable {
    using Strings for uint256;

    uint256 public constant MAX_SUPPLY = 2048;
    uint256 public constant EDITIONS = 8;
    /// @dev About 10% of supply, the same share as the original 26 of 256. // OWNER DECISION
    uint256 public constant MAX_RESERVE = 208;
    uint256 public constant MAX_PER_WALLET = 2;
    uint256 public constant ROYALTY_BPS = 500;

    IncidentRegistry public immutable registry;
    IRenderer public renderer;
    uint256 public price;
    bool public locked;
    uint256 public totalSupply;
    uint256 public immutable reserved;
    mapping(address => uint256) public mintedBy;

    uint256 private _cursor;

    event RendererSet(address renderer);
    event PriceSet(uint256 price);
    event Locked();

    error IsLocked();
    error NotLocked();
    error NotReady();
    error BadReserve();
    error BadQuantity();
    error WalletCap();
    error SoldOut();
    error WrongPayment();
    error WithdrawFailed();
    error RenounceDisabled();

    /// @param name_ collection name // OWNER DECISION
    /// @param price_ mint price in wei // OWNER DECISION
    /// @param reserveIds token ids minted to the owner here, at most MAX_RESERVE // OWNER DECISION
    constructor(
        string memory name_,
        string memory symbol_,
        address owner_,
        IncidentRegistry registry_,
        uint256 price_,
        uint256[] memory reserveIds
    ) ERC721(name_, symbol_) Ownable(owner_) {
        if (reserveIds.length > MAX_RESERVE) revert BadReserve();
        registry = registry_;
        price = price_;
        for (uint256 i; i < reserveIds.length; ++i) {
            if (reserveIds[i] >= MAX_SUPPLY) revert BadReserve();
            _mint(owner_, reserveIds[i]); // reverts on a duplicate id
        }
        totalSupply = reserveIds.length;
        reserved = reserveIds.length;
    }

    // ------------------------------------------------------------------ mint

    /// @notice Mint the next `qty` unminted ids. Exact payment, 2 per wallet.
    /// @dev Uses `_mint`, not `_safeMint`: no callback into the receiver.
    function mint(uint256 qty) external payable {
        if (!locked) revert NotLocked();
        if (qty == 0) revert BadQuantity();
        if (mintedBy[msg.sender] + qty > MAX_PER_WALLET) revert WalletCap();
        if (totalSupply + qty > MAX_SUPPLY) revert SoldOut();
        if (msg.value != price * qty) revert WrongPayment();

        mintedBy[msg.sender] += qty;
        totalSupply += qty;
        uint256 id = _cursor;
        for (uint256 i; i < qty; ++i) {
            while (_ownerOf(id) != address(0)) ++id;
            _mint(msg.sender, id);
            ++id;
        }
        _cursor = id;
    }

    // ----------------------------------------------------------------- owner

    function setRenderer(IRenderer renderer_) external onlyOwner {
        if (locked) revert IsLocked();
        renderer = renderer_;
        emit RendererSet(address(renderer_));
    }

    function setPrice(uint256 price_) external onlyOwner {
        if (locked) revert IsLocked();
        price = price_;
        emit PriceSet(price_);
    }

    /// @notice Freeze renderer and price and open the mint. Irreversible.
    function lock() external onlyOwner {
        if (locked) revert IsLocked();
        if (address(renderer) == address(0) || !registry.locked()) revert NotReady();
        locked = true;
        emit Locked();
    }

    function withdraw() external onlyOwner {
        (bool ok,) = owner().call{value: address(this).balance}("");
        if (!ok) revert WithdrawFailed();
    }

    /// @dev Withdrawals and royalties both go to the owner, so there must always be one.
    function renounceOwnership() public pure override {
        revert RenounceDisabled();
    }

    // -------------------------------------------------------------- metadata

    function tokenURI(uint256 id) public view override returns (string memory) {
        _requireOwned(id);
        Incident memory inc = registry.get(id / EDITIONS);
        uint256 edition = id % EDITIONS;
        string memory svg = renderer.render(inc, uint8(edition));
        return string.concat(
            "data:application/json;base64,",
            Base64.encode(
                abi.encodePacked(
                    '{"name":"',
                    name(),
                    " #",
                    id.toString(),
                    ": ",
                    inc.label,
                    '","description":"A record of a historic security incident, drawn entirely on-chain from its public transaction hash. One of 8 editions. Art is CC0.",',
                    _attributes(inc, edition),
                    ',"image":"data:image/svg+xml;base64,',
                    Base64.encode(bytes(svg)),
                    '"}'
                )
            )
        );
    }

    function chainName(uint32 chainId) public pure returns (string memory) {
        if (chainId == 0) return "Bitcoin";
        if (chainId == 1) return "Ethereum";
        if (chainId == 56) return "BNB Chain";
        if (chainId == 42161) return "Arbitrum";
        if (chainId == 8453) return "Base";
        if (chainId == 10) return "Optimism";
        if (chainId == 137) return "Polygon";
        if (chainId == 250) return "Fantom";
        if (chainId == 43114) return "Avalanche";
        if (chainId == 146) return "Sonic";
        if (chainId == 81457) return "Blast";
        if (chainId == 100) return "Gnosis";
        if (chainId == 25) return "Cronos";
        if (chainId == 30) return "Rootstock";
        if (chainId == 122) return "Fuse";
        if (chainId == 239) return "TAC";
        if (chainId == 295) return "Hedera";
        if (chainId == 324) return "zkSync Era";
        if (chainId == 369) return "PulseChain";
        if (chainId == 33139) return "ApeChain";
        if (chainId == 34443) return "Mode";
        if (chainId == 59144) return "Linea";
        return string.concat("Chain ", uint256(chainId).toString());
    }

    function _attributes(Incident memory inc, uint256 edition) private view returns (bytes memory) {
        return abi.encodePacked(
            '"attributes":[{"trait_type":"Incident","value":"',
            inc.label,
            '"},{"trait_type":"Year","value":"',
            uint256(inc.year).toString(),
            '"},{"trait_type":"Class","value":"',
            renderer.className(inc.vulnClass),
            '"},{"trait_type":"Loss Tier","value":"',
            uint256(inc.lossTier).toString(),
            '"},{"trait_type":"Chain","value":"',
            chainName(inc.chainId),
            '"},{"trait_type":"Edition","value":"',
            _editionAttributes(edition)
        );
    }

    function _editionAttributes(uint256 edition) private pure returns (bytes memory) {
        return
            abi.encodePacked(
                (edition + 1).toString(), '"},{"trait_type":"Reading","value":"', readingName(edition), '"}]'
            );
    }

    /// @notice Name of the reading an edition shows (edition 0..7). The art prints the same word in capitals.
    function readingName(uint256 edition) public pure returns (string memory) {
        if (edition == 0) return "Integrity";
        if (edition == 1) return "Anomaly";
        if (edition == 2) return "Fracture";
        if (edition == 3) return "Absence";
        if (edition == 4) return "Residue";
        if (edition == 5) return "Echo";
        if (edition == 6) return "Reconstruction";
        return "Memory";
    }

    // --------------------------------------------------------------- royalty

    /// @notice 5% to whoever owns the contract at the time of the sale.
    function royaltyInfo(uint256, uint256 salePrice) external view returns (address, uint256) {
        return (owner(), salePrice * ROYALTY_BPS / 10_000);
    }

    function supportsInterface(bytes4 interfaceId) public view override(ERC721, IERC165) returns (bool) {
        return interfaceId == type(IERC2981).interfaceId || super.supportsInterface(interfaceId);
    }
}
