// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";
import {Incident, IRenderer} from "../Types.sol";

/// @title RendererV1
/// @notice LEGACY. The first artwork (glyph grid), kept for the record only. Nothing deploys it;
/// the live renderer is src/Renderer.sol. Unchanged apart from the name and the import path.
///
/// @notice Pure SVG generator. Same incident and edition always give the same
/// bytes. No storage, no owner, no external calls.
///
/// Layout: 1000 x 1000 canvas, 16 x 16 grid of 50 px cells at (100,100).
///  - glyphs:   one nibble per cell from keccak256(abi.encode(txHash, edition)),
///              re-hashed to extend
///  - density:  lossTier decides how many cells are drawn
///  - palette:  one accent colour per vulnClass
///  - fracture: derived from the raw txHash only, so all 8 editions of an
///              incident share it. Cells past the break are slipped and dimmed.
contract RendererV1 is IRenderer {
    using Strings for uint256;

    uint256 internal constant EDITIONS = 8;

    struct Fracture {
        bool stepped; // staircase on grid lines, else a straight diagonal
        uint256 rot; // quarter turns of the whole field, 0..3
        int256 a; // top end of the break (px in grid space, or column if stepped)
        int256 b; // bottom end
        int256 dx; // slip of the far side
        int256 dy;
    }

    string internal constant DEFS = "<defs>"
        '<pattern id="p" width="50" height="50" patternUnits="userSpaceOnUse"><rect width="2" height="2" fill="#2a2a30"/></pattern>'
        '<rect id="a" x="8" y="21" width="34" height="8"/>' '<rect id="b" x="21" y="8" width="8" height="34"/>'
        '<circle id="c" cx="25" cy="25" r="6"/>' '<path id="d" d="M21 8h8v13h13v8h-13v13h-8v-13h-13v-8h13z"/>'
        '<path id="e" d="M11 42V11H42" fill="none" stroke="currentColor" stroke-width="6"/>'
        '<path id="f" d="M8 11H39V42" fill="none" stroke="currentColor" stroke-width="6"/>'
        '<path id="g" d="M39 8V39H8" fill="none" stroke="currentColor" stroke-width="6"/>'
        '<path id="h" d="M42 39H11V8" fill="none" stroke="currentColor" stroke-width="6"/>'
        '<rect id="i" x="8" y="8" width="34" height="34"/>'
        '<circle id="j" cx="25" cy="25" r="13" fill="none" stroke="currentColor" stroke-width="6"/>'
        '<path id="k" d="M10 40L40 10" fill="none" stroke="currentColor" stroke-width="6"/>'
        '<path id="l" d="M10 10L40 40" fill="none" stroke="currentColor" stroke-width="6"/>'
        '<path id="m" d="M8 13h34v8h-34zM8 29h34v8h-34z"/>' '<rect id="n" x="18" y="18" width="14" height="14"/>'
        '<rect id="o" x="8" y="25" width="34" height="17"/>' "</defs>";

    function render(Incident calldata inc, uint8 edition) external pure returns (string memory) {
        require(edition < EDITIONS, "edition");
        Fracture memory f = _fracture(inc.txHash);
        string memory accent = _accent(inc.vulnClass);
        (bytes memory near, bytes memory far) =
            _cells(keccak256(abi.encode(inc.txHash, edition)), f, _threshold(inc.lossTier));

        return string(
            abi.encodePacked(
                '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1000" font-family="monospace" font-size="22">',
                DEFS,
                '<rect width="1000" height="1000" fill="#0b0b0d"/><rect x="99" y="99" width="802" height="802" fill="url(#p)"/>',
                _field(f, accent, near, far),
                _footer(inc, accent),
                "</svg>"
            )
        );
    }

    function className(uint8 vulnClass) external pure returns (string memory) {
        if (vulnClass == 0) return "Reentrancy";
        if (vulnClass == 1) return "Oracle Manipulation";
        if (vulnClass == 2) return "Access Control";
        if (vulnClass == 3) return "Bridge";
        if (vulnClass == 4) return "Logic Error";
        if (vulnClass == 5) return "Key Compromise";
        if (vulnClass == 6) return "Flash Loan";
        return "Other";
    }

    // ------------------------------------------------------------------ parts

    function _field(Fracture memory f, string memory accent, bytes memory near, bytes memory far)
        private
        pure
        returns (bytes memory)
    {
        return abi.encodePacked(
            '<g transform="rotate(',
            (f.rot * 90).toString(),
            ' 500 500)" color="',
            accent,
            '" fill="currentColor"><g opacity=".95">',
            near,
            '</g><g opacity=".42" transform="translate(',
            Strings.toStringSigned(f.dx),
            " ",
            Strings.toStringSigned(f.dy),
            ')">',
            far,
            '</g><path d="',
            _breakPath(f),
            '" fill="none" stroke="#ececec" stroke-width="3"/></g>'
        );
    }

    function _footer(Incident calldata inc, string memory accent) private pure returns (bytes memory) {
        return abi.encodePacked(
            '<text x="100" y="962" fill="#ececec">&gt; ',
            inc.chainId == 0 ? "" : "0x", // chain id 0 is Bitcoin, whose ids carry no prefix
            _hex4(bytes4(inc.txHash)),
            "...",
            _hex4(bytes4(uint32(uint256(inc.txHash)))),
            '</text><text x="900" y="962" fill="',
            accent,
            '" text-anchor="end">',
            uint256(inc.year).toString(),
            "</text>"
        );
    }

    function _cells(bytes32 seed, Fracture memory f, uint256 thr)
        private
        pure
        returns (bytes memory near, bytes memory far)
    {
        bytes32 s = seed; // glyph stream
        bytes32 m = keccak256(abi.encode(seed, "density")); // density stream
        for (uint256 r; r < 16; ++r) {
            int256 bx = _boundary(f, r);
            bytes memory rn;
            bytes memory rf;
            for (uint256 c; c < 16; ++c) {
                uint256 n = (r * 16 + c) % 64;
                if (n == 0 && r != 0) {
                    s = keccak256(abi.encode(s));
                    m = keccak256(abi.encode(m));
                }
                uint256 glyph = (uint256(s) >> (n * 4)) & 15;
                if (glyph == 0 || ((uint256(m) >> (n * 4)) & 15) >= thr) continue;
                int256 x = int256(c * 50);
                // the cell a diagonal break passes through is left void
                if (!f.stepped && bx >= x && bx < x + 50) continue;
                bytes memory u = abi.encodePacked(
                    '<use href="#',
                    bytes1(uint8(96 + glyph)),
                    '" x="',
                    (100 + c * 50).toString(),
                    '" y="',
                    (100 + r * 50).toString(),
                    '"/>'
                );
                if (x >= bx) rf = bytes.concat(rf, u);
                else rn = bytes.concat(rn, u);
            }
            near = bytes.concat(near, rn);
            far = bytes.concat(far, rf);
        }
    }

    // --------------------------------------------------------------- fracture

    function _fracture(bytes32 h) private pure returns (Fracture memory f) {
        uint256 b0 = uint8(h[0]);
        f.rot = b0 & 3;
        f.stepped = (b0 & 4) != 0;
        if (f.stepped) {
            f.a = int256(3 + uint256(uint8(h[1])) % 11); // column 3..13
            f.b = int256(3 + uint256(uint8(h[2])) % 11);
            if (f.b == f.a) f.b = f.a > 8 ? f.a - 3 : f.a + 3;
        } else {
            f.a = int256(150 + uint256(uint8(h[1])) * 500 / 255); // px 150..650
            f.b = int256(150 + uint256(uint8(h[2])) * 500 / 255);
        }
        f.dx = int256(6 + uint256(uint8(h[3])) % 11); // 6..16
        uint256 b4 = uint8(h[4]);
        f.dy = int256(8 + (b4 >> 1) % 17); // 8..24
        if (b4 & 1 == 1) f.dy = -f.dy;
    }

    /// @dev x of the break (px, grid space) for row r.
    function _boundary(Fracture memory f, uint256 r) private pure returns (int256) {
        if (f.stepped) return (f.a + (f.b - f.a) * int256(r / 4) / 3) * 50;
        return f.a + (f.b - f.a) * int256(2 * r + 1) / 32;
    }

    function _breakPath(Fracture memory f) private pure returns (bytes memory p) {
        if (!f.stepped) {
            return abi.encodePacked("M", _px(f.a), " 100L", _px(f.b), " 900");
        }
        p = abi.encodePacked("M", _px(_boundary(f, 0)), " 100");
        for (uint256 k = 1; k < 4; ++k) {
            p = abi.encodePacked(p, "V", (100 + k * 200).toString(), "H", _px(_boundary(f, k * 4)));
        }
        p = abi.encodePacked(p, "V900");
    }

    function _px(int256 gridX) private pure returns (string memory) {
        return uint256(gridX + 100).toString();
    }

    // ---------------------------------------------------------------- tables

    /// @dev cells drawn when density nibble < threshold: about 31/44/56/75/94 %
    function _threshold(uint8 lossTier) private pure returns (uint256) {
        if (lossTier <= 1) return 5;
        if (lossTier == 2) return 7;
        if (lossTier == 3) return 9;
        if (lossTier == 4) return 12;
        return 15;
    }

    function _accent(uint8 vulnClass) private pure returns (string memory) {
        if (vulnClass == 0) return "#ff3b3b"; // reentrancy
        if (vulnClass == 1) return "#ffb000"; // oracle manipulation
        if (vulnClass == 2) return "#b388ff"; // access control
        if (vulnClass == 3) return "#29b6f6"; // bridge
        if (vulnClass == 4) return "#39ff14"; // logic error
        if (vulnClass == 5) return "#ff4fa3"; // key compromise
        if (vulnClass == 6) return "#00e5c7"; // flash loan
        return "#d0d0d0"; // other
    }

    function _hex4(bytes4 v) private pure returns (bytes memory out) {
        bytes16 digits = "0123456789abcdef";
        out = new bytes(8);
        for (uint256 i; i < 4; ++i) {
            out[2 * i] = digits[uint8(v[i]) >> 4];
            out[2 * i + 1] = digits[uint8(v[i]) & 15];
        }
    }
}
