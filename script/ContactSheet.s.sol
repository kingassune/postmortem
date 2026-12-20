// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console2} from "forge-std/Script.sol";
import {Base64} from "@openzeppelin/contracts/utils/Base64.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";
import {Renderer} from "../src/Renderer.sol";
import {IncidentData} from "../src/IncidentData.sol";
import {Incident} from "../src/Types.sol";

/// @notice Renders one edition of each of the 256 incidents to
/// art/contact-sheet.html from the real dataset. No chain, no keys:
///   forge script script/ContactSheet.s.sol
/// Set EDITION=0..7 to pick which of the 8 editions is shown (default 0).
contract ContactSheet is Script {
    using Strings for uint256;

    string constant OUT = "art/contact-sheet.html";

    function run() external {
        Renderer r = new Renderer();
        uint8 edition = uint8(vm.envOr("EDITION", uint256(0)));
        vm.writeFile(
            OUT,
            string.concat(
                "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">"
                "<title>POSTMORTEM contact sheet (256 incidents)</title>"
                "<meta name=\"claude:search\" content=\"Contact sheet for the POSTMORTEM on-chain art collection: one generative SVG artwork for each of 256 historic crypto security incidents, drawn from the incident's transaction hash. Fields of coloured slabs split by a fracture line, with a colour-split glitch, in a grid with the incident name, year, class and loss tier under each.\"><style>"
                "body{margin:0;padding:24px;background:#050506;color:#cfcfcf;font:13px/1.4 monospace}"
                "h1{font-size:18px;margin:0 0 4px}p{margin:0 0 20px;color:#8a8a90;max-width:900px}"
                ".g{display:grid;grid-template-columns:repeat(auto-fill,minmax(180px,1fr));gap:14px 8px}"
                "figure{margin:0}img{width:100%;display:block;background:#121212}"
                "figcaption{padding:4px 0 0;color:#9a9aa0}figcaption b{color:#e6e6e6;font-weight:400;display:block}"
                "</style></head><body><h1>POSTMORTEM contact sheet</h1>" "<p>256 incidents, edition ",
                uint256(edition + 1).toString(),
                " of 8 shown for each. Every image is the exact SVG the on-chain Renderer returns for the real transaction hash. "
                "The other seven editions of an incident share its fracture and plan and show the other seven readings of it.</p><div class=\"g\">\n"
            )
        );

        uint256 maxLen;
        uint256 n;
        for (uint256 k; k < IncidentData.BATCHES; ++k) {
            Incident[] memory b = IncidentData.batch(k);
            for (uint256 i; i < b.length; ++i) {
                bytes memory svg = bytes(r.render(b[i], edition));
                if (svg.length > maxLen) maxLen = svg.length;
                vm.writeLine(
                    OUT,
                    string.concat(
                        "<figure><img loading=\"lazy\" alt=\"",
                        b[i].label,
                        "\" src=\"data:image/svg+xml;base64,",
                        Base64.encode(svg),
                        "\"><figcaption><b>",
                        (n + 1).toString(),
                        ". ",
                        b[i].label,
                        "</b>",
                        uint256(b[i].year).toString(),
                        " &middot; ",
                        r.className(b[i].vulnClass),
                        " &middot; tier ",
                        uint256(b[i].lossTier).toString(),
                        "</figcaption></figure>"
                    )
                );
                ++n;
            }
        }
        vm.writeLine(OUT, "</div></body></html>");
        console2.log("incidents rendered:", n);
        console2.log("largest SVG (bytes):", maxLen);
        require(maxLen < 12_000, "SVG over 12 KB");
    }
}
