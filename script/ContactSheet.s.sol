// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console2} from "forge-std/Script.sol";
import {Base64} from "@openzeppelin/contracts/utils/Base64.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";
import {Renderer} from "../src/Renderer.sol";
import {Incident} from "../src/Types.sol";

/// @notice Milestone 1. Renders all 256 pieces with PLACEHOLDER hashes to
/// art/contact-sheet.html. No chain, no keys:
///   forge script script/ContactSheet.s.sol
/// The placeholder hashes are keccak256("POSTMORTEM placeholder", i). They are
/// not real transactions and must never be seeded into the registry.
contract ContactSheet is Script {
    using Strings for uint256;

    string constant OUT = "art/contact-sheet.html";

    function placeholder(uint256 i) public pure returns (Incident memory inc) {
        inc.txHash = keccak256(abi.encode("POSTMORTEM placeholder", i));
        inc.year = uint16(2016 + i % 10);
        inc.vulnClass = uint8(i % 8); // every palette appears 4 times
        inc.lossTier = uint8(1 + (i / 8 + i) % 5);
        inc.chainId = 1;
        inc.label = string.concat("PLACEHOLDER ", i < 9 ? "0" : "", (i + 1).toString());
    }

    function run() external {
        Renderer r = new Renderer();
        vm.writeFile(
            OUT,
            "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">"
            "<title>POSTMORTEM contact sheet (placeholder hashes)</title>"
            "<meta name=\"claude:search\" content=\"Contact sheet of 256 generative SVG artworks for the POSTMORTEM on-chain art collection, 32 rows of 8 editions each. Dark terminal-style glyph grids with a fracture line, rendered from placeholder hashes for a review of the look.\"><style>"
            "body{margin:0;padding:24px;background:#050506;color:#cfcfcf;font:14px/1.5 monospace}"
            "h1{font-size:18px;margin:0 0 4px}p{margin:0 0 20px;color:#8a8a90;max-width:900px}"
            "section{margin:0 0 28px}h2{font-size:13px;font-weight:400;margin:0 0 8px;color:#9a9aa0}"
            ".row{display:grid;grid-template-columns:repeat(8,1fr);gap:6px}"
            ".row img{width:100%;display:block;background:#0b0b0d}"
            "@media(max-width:700px){.row{grid-template-columns:repeat(4,1fr)}}"
            "</style></head><body><h1>POSTMORTEM contact sheet</h1>"
            "<p>256 pieces: 32 incidents (rows) x 8 editions. Every hash here is a PLACEHOLDER, not a real transaction. "
            "Each image is the exact SVG the on-chain Renderer returns. Editions of one incident share the fracture and differ in glyphs.</p>\n"
        );

        uint256 maxLen;
        uint256 total;
        for (uint256 i; i < 32; ++i) {
            Incident memory inc = placeholder(i);
            vm.writeLine(
                OUT,
                string.concat(
                    "<section><h2>",
                    inc.label,
                    " &middot; class ",
                    r.className(inc.vulnClass),
                    " &middot; loss tier ",
                    uint256(inc.lossTier).toString(),
                    " &middot; ",
                    uint256(inc.year).toString(),
                    "</h2><div class=\"row\">"
                )
            );
            for (uint8 e; e < 8; ++e) {
                bytes memory svg = bytes(r.render(inc, e));
                if (svg.length > maxLen) maxLen = svg.length;
                total += svg.length;
                vm.writeLine(
                    OUT,
                    string.concat(
                        "<img loading=\"lazy\" alt=\"",
                        inc.label,
                        " edition ",
                        uint256(e + 1).toString(),
                        "\" src=\"data:image/svg+xml;base64,",
                        Base64.encode(svg),
                        "\">"
                    )
                );
                if (i < 8 && e == 0) vm.writeFile(string.concat("art/sample-", i.toString(), ".svg"), string(svg));
            }
            vm.writeLine(OUT, "</div></section>");
        }
        vm.writeLine(OUT, "</body></html>");
        console2.log("largest SVG (bytes):", maxLen);
        console2.log("mean SVG (bytes):", total / 256);
        require(maxLen < 12_000, "SVG over 12 KB");
    }
}
