// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IERC2981} from "@openzeppelin/contracts/interfaces/IERC2981.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {Postmortem} from "../src/Postmortem.sol";
import {IncidentRegistry} from "../src/IncidentRegistry.sol";
import {Renderer} from "../src/Renderer.sol";
import {IncidentData} from "../src/IncidentData.sol";
import {Incident, IRenderer} from "../src/Types.sol";

contract Rejector {
    function withdraw(Postmortem p) external {
        p.withdraw();
    }
}

abstract contract Base is Test {
    uint256 constant PRICE = 0.01 ether;
    address owner = makeAddr("owner");
    IncidentRegistry registry;
    Renderer renderer;
    Postmortem nft;

    function reserveIds() internal pure returns (uint256[] memory ids) {
        ids = new uint256[](26);
        for (uint256 i; i < 26; ++i) {
            ids[i] = i * 8; // first edition of incidents 0..25
        }
    }

    function deploy() internal {
        vm.startPrank(owner);
        registry = new IncidentRegistry(owner);
        renderer = new Renderer();
        nft = new Postmortem("POSTMORTEM", "PM", owner, registry, PRICE, reserveIds());
        vm.stopPrank();
    }

    function seedAndLock() internal {
        vm.startPrank(owner);
        registry.seed(IncidentData.all());
        registry.lock();
        nft.setRenderer(renderer);
        nft.lock();
        vm.stopPrank();
    }

    function buyer(uint256 i) internal returns (address a) {
        a = address(uint160(0xB0000 + i));
        vm.deal(a, 1 ether);
    }

    function mintOut() internal {
        for (uint256 i; nft.totalSupply() < 256; ++i) {
            vm.prank(buyer(i));
            nft.mint{value: 2 * PRICE}(2);
        }
    }
}

contract RegistryTest is Base {
    function setUp() public {
        deploy();
    }

    function test_seedEmitsOneEventPerRecord() public {
        Incident[] memory all = IncidentData.all();
        vm.recordLogs();
        vm.prank(owner);
        registry.seed(all);
        assertEq(vm.getRecordedLogs().length, 32);
        assertEq(registry.count(), 32);
        for (uint256 i; i < 32; ++i) {
            Incident memory r = registry.get(i);
            assertEq(r.txHash, all[i].txHash);
            assertEq(r.label, all[i].label);
            assertEq(r.year, all[i].year);
        }
    }

    function test_seedInBatches() public {
        Incident[] memory all = IncidentData.all();
        Incident[] memory a = new Incident[](10);
        Incident[] memory b = new Incident[](22);
        for (uint256 i; i < 32; ++i) {
            if (i < 10) a[i] = all[i];
            else b[i - 10] = all[i];
        }
        vm.startPrank(owner);
        registry.seed(a);
        vm.expectRevert(IncidentRegistry.NotFull.selector);
        registry.lock();
        registry.seed(b);
        registry.lock();
        vm.stopPrank();
        assertTrue(registry.locked());
    }

    function test_onlyOwnerSeedsAndLocks() public {
        Incident[] memory all = IncidentData.all();
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, address(this)));
        registry.seed(all);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, address(this)));
        registry.lock();
    }

    function test_cannotExceed32() public {
        Incident[] memory all = IncidentData.all();
        Incident[] memory one = new Incident[](1);
        one[0] = Incident(keccak256("extra"), 2020, 0, 1, 1, "Extra");
        vm.startPrank(owner);
        registry.seed(all);
        vm.expectRevert(IncidentRegistry.TooMany.selector);
        registry.seed(one);
    }

    function test_afterLockSeedAndLockRevert() public {
        Incident[] memory one = new Incident[](1);
        one[0] = Incident(keccak256("extra"), 2020, 0, 1, 1, "Extra");
        vm.startPrank(owner);
        registry.seed(IncidentData.all());
        registry.lock();
        vm.expectRevert(IncidentRegistry.RegistryLocked.selector);
        registry.seed(one);
        vm.expectRevert(IncidentRegistry.RegistryLocked.selector);
        registry.lock();
    }

    function test_rejectsBadRecords() public {
        _bad(Incident(bytes32(0), 2020, 0, 1, 1, "x"));
        _bad(Incident(keccak256("a"), 2008, 0, 1, 1, "x"));
        _bad(Incident(keccak256("a"), 2020, 8, 1, 1, "x"));
        _bad(Incident(keccak256("a"), 2020, 0, 0, 1, "x"));
        _bad(Incident(keccak256("a"), 2020, 0, 6, 1, "x"));
        _bad(Incident(keccak256("a"), 2020, 0, 1, 1, ""));
        _bad(Incident(keccak256("a"), 2020, 0, 1, 1, 'quote"'));
        _bad(Incident(keccak256("a"), 2020, 0, 1, 1, "<tag>"));
        _bad(Incident(keccak256("a"), 2020, 0, 1, 1, "back\\slash"));
        _bad(
            Incident(keccak256("a"), 2020, 0, 1, 1, "0123456789012345678901234567890123456789012345678901234567890123x")
        );
    }

    function test_rejectsDuplicateHash() public {
        Incident[] memory two = new Incident[](2);
        two[0] = Incident(keccak256("a"), 2020, 0, 1, 1, "A");
        two[1] = Incident(keccak256("a"), 2021, 1, 2, 1, "B");
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(IncidentRegistry.BadRecord.selector, 1));
        registry.seed(two);
    }

    function test_getUnknownReverts() public {
        vm.expectRevert(abi.encodeWithSelector(IncidentRegistry.UnknownIncident.selector, 0));
        registry.get(0);
    }

    function _bad(Incident memory inc) private {
        Incident[] memory one = new Incident[](1);
        one[0] = inc;
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(IncidentRegistry.BadRecord.selector, 0));
        registry.seed(one);
    }
}

contract MintTest is Base {
    function setUp() public {
        deploy();
    }

    function test_reserveMintedToOwnerAtDeploy() public view {
        assertEq(nft.totalSupply(), 26);
        assertEq(nft.balanceOf(owner), 26);
        uint256[] memory ids = reserveIds();
        for (uint256 i; i < 26; ++i) {
            assertEq(nft.ownerOf(ids[i]), owner);
        }
    }

    function test_constructorRejectsBadReserve() public {
        uint256[] memory short = new uint256[](25);
        vm.expectRevert(Postmortem.BadReserve.selector);
        new Postmortem("P", "P", owner, registry, PRICE, short);
        uint256[] memory ids = reserveIds();
        ids[3] = 256;
        vm.expectRevert(Postmortem.BadReserve.selector);
        new Postmortem("P", "P", owner, registry, PRICE, ids);
        ids[3] = ids[4];
        vm.expectRevert();
        new Postmortem("P", "P", owner, registry, PRICE, ids);
    }

    function test_mintClosedBeforeLock() public {
        vm.prank(buyer(1));
        vm.expectRevert(Postmortem.NotLocked.selector);
        nft.mint{value: PRICE}(1);
    }

    function test_mintSkipsReservedIds() public {
        seedAndLock();
        address a = buyer(1);
        vm.prank(a);
        nft.mint{value: 2 * PRICE}(2);
        assertEq(nft.ownerOf(1), a); // id 0 is reserved
        assertEq(nft.ownerOf(2), a);
        address b = buyer(2);
        vm.prank(b);
        nft.mint{value: PRICE}(1);
        assertEq(nft.ownerOf(3), b);
        assertEq(nft.totalSupply(), 29);
    }

    function test_priceEnforcedExactly() public {
        seedAndLock();
        address a = buyer(1);
        vm.startPrank(a);
        vm.expectRevert(Postmortem.WrongPayment.selector);
        nft.mint{value: PRICE - 1}(1);
        vm.expectRevert(Postmortem.WrongPayment.selector);
        nft.mint{value: PRICE + 1}(1);
        vm.expectRevert(Postmortem.WrongPayment.selector);
        nft.mint{value: PRICE}(2);
        vm.expectRevert(Postmortem.BadQuantity.selector);
        nft.mint(0);
    }

    function test_perWalletCap() public {
        seedAndLock();
        address a = buyer(1);
        vm.startPrank(a);
        vm.expectRevert(Postmortem.WalletCap.selector);
        nft.mint{value: 3 * PRICE}(3);
        nft.mint{value: PRICE}(1);
        nft.mint{value: PRICE}(1);
        vm.expectRevert(Postmortem.WalletCap.selector);
        nft.mint{value: PRICE}(1);
        assertEq(nft.mintedBy(a), 2);
    }

    function test_supplyCap() public {
        seedAndLock();
        mintOut();
        assertEq(nft.totalSupply(), 256);
        for (uint256 id; id < 256; ++id) {
            assertTrue(nft.ownerOf(id) != address(0));
        }
        vm.prank(buyer(9999));
        vm.expectRevert(Postmortem.SoldOut.selector);
        nft.mint{value: PRICE}(1);
        assertEq(address(nft).balance, 230 * PRICE);
    }

    function test_lastTokenCannotBeOversold() public {
        seedAndLock();
        for (uint256 i; nft.totalSupply() < 254; ++i) {
            vm.prank(buyer(i));
            nft.mint{value: 2 * PRICE}(2);
        }
        vm.prank(buyer(7001));
        nft.mint{value: PRICE}(1);
        vm.prank(buyer(7002));
        vm.expectRevert(Postmortem.SoldOut.selector);
        nft.mint{value: 2 * PRICE}(2);
    }

    function test_withdraw() public {
        seedAndLock();
        vm.prank(buyer(1));
        nft.mint{value: 2 * PRICE}(2);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, address(this)));
        nft.withdraw();
        vm.prank(owner);
        nft.withdraw();
        assertEq(owner.balance, 2 * PRICE);
        assertEq(address(nft).balance, 0);
    }

    function test_withdrawFailureReverts() public {
        seedAndLock();
        vm.prank(buyer(1));
        nft.mint{value: PRICE}(1);
        Rejector r = new Rejector();
        vm.prank(owner);
        nft.transferOwnership(address(r));
        vm.expectRevert(Postmortem.WithdrawFailed.selector);
        r.withdraw(nft);
    }

    function test_royaltyIsFivePercentToOwner() public {
        (address to, uint256 amt) = nft.royaltyInfo(0, 1 ether);
        assertEq(to, owner);
        assertEq(amt, 0.05 ether);
        address next = makeAddr("next");
        vm.prank(owner);
        nft.transferOwnership(next);
        (to,) = nft.royaltyInfo(77, 1 ether);
        assertEq(to, next);
        assertTrue(nft.supportsInterface(type(IERC2981).interfaceId));
        assertTrue(nft.supportsInterface(type(IERC721).interfaceId));
        assertFalse(nft.supportsInterface(0xffffffff));
    }

    function testFuzz_royalty(uint256 id, uint128 sale) public view {
        (, uint256 amt) = nft.royaltyInfo(id, sale);
        assertEq(amt, uint256(sale) * 500 / 10_000);
    }

    function test_renounceDisabled() public {
        vm.prank(owner);
        vm.expectRevert(Postmortem.RenounceDisabled.selector);
        nft.renounceOwnership();
    }

    function test_settersBeforeLock() public {
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, address(this)));
        nft.setPrice(1);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, address(this)));
        nft.setRenderer(renderer);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, address(this)));
        nft.lock();
        vm.startPrank(owner);
        nft.setPrice(0.5 ether);
        assertEq(nft.price(), 0.5 ether);
        vm.expectRevert(Postmortem.NotReady.selector); // no renderer yet
        nft.lock();
        nft.setRenderer(renderer);
        vm.expectRevert(Postmortem.NotReady.selector); // registry not locked yet
        nft.lock();
    }

    function test_afterLockEverySetterReverts() public {
        seedAndLock();
        vm.startPrank(owner);
        vm.expectRevert(Postmortem.IsLocked.selector);
        nft.setPrice(1);
        vm.expectRevert(Postmortem.IsLocked.selector);
        nft.setRenderer(IRenderer(address(1)));
        vm.expectRevert(Postmortem.IsLocked.selector);
        nft.lock();
        vm.expectRevert(IncidentRegistry.RegistryLocked.selector);
        registry.lock();
        Incident[] memory one = new Incident[](1);
        one[0] = Incident(keccak256("x"), 2020, 0, 1, 1, "X");
        vm.expectRevert(IncidentRegistry.RegistryLocked.selector);
        registry.seed(one);
        vm.stopPrank();
        assertEq(nft.price(), PRICE);
        assertEq(address(nft.renderer()), address(renderer));
    }

    /// Any caller, any quantity: either the mint obeys every rule or it reverts.
    function testFuzz_mint(address who, uint8 qty, uint96 pay, uint8 already) public {
        vm.assume(who != address(0) && who != owner);
        seedAndLock();
        already = uint8(bound(already, 0, 2));
        vm.deal(who, uint256(pay) + 1 ether);
        if (already > 0) {
            vm.prank(who);
            nft.mint{value: PRICE * already}(already);
        }
        uint256 supplyBefore = nft.totalSupply();
        uint256 balBefore = nft.balanceOf(who);
        bool shouldPass = qty > 0 && uint256(already) + qty <= 2 && pay == PRICE * qty;
        vm.prank(who);
        if (!shouldPass) vm.expectRevert();
        nft.mint{value: pay}(qty);
        if (shouldPass) {
            assertEq(nft.totalSupply(), supplyBefore + qty);
            assertEq(nft.balanceOf(who), balBefore + qty);
            assertEq(nft.mintedBy(who), uint256(already) + qty);
        } else {
            assertEq(nft.totalSupply(), supplyBefore);
        }
        assertLe(nft.mintedBy(who), 2);
        assertEq(address(nft).balance, (nft.totalSupply() - 26) * PRICE);
    }
}

contract MetadataTest is Base {
    function setUp() public {
        deploy();
        seedAndLock();
    }

    function test_tokenURIUnmintedReverts() public {
        vm.expectRevert();
        nft.tokenURI(1);
    }

    function test_chainNames() public view {
        assertEq(nft.chainName(0), "Bitcoin");
        assertEq(nft.chainName(1), "Ethereum");
        assertEq(nft.chainName(10), "Optimism");
        assertEq(nft.chainName(56), "BNB Chain");
        assertEq(nft.chainName(137), "Polygon");
        assertEq(nft.chainName(8453), "Base");
        assertEq(nft.chainName(42161), "Arbitrum");
        assertEq(nft.chainName(43114), "Avalanche");
        assertEq(nft.chainName(81457), "Blast");
        assertEq(nft.chainName(999), "Chain 999");
    }

    function test_classNamesAndPalettes() public view {
        string[8] memory names = [
            "Reentrancy",
            "Oracle Manipulation",
            "Access Control",
            "Bridge",
            "Logic Error",
            "Key Compromise",
            "Flash Loan",
            "Other"
        ];
        string[8] memory accents =
            ["#ff3b3b", "#ffb000", "#b388ff", "#29b6f6", "#39ff14", "#ff4fa3", "#00e5c7", "#d0d0d0"];
        for (uint8 c; c < 8; ++c) {
            assertEq(renderer.className(c), names[c]);
            Incident memory inc = Incident(keccak256(abi.encode(c)), 2020, c, 3, 1, "X");
            assertTrue(_contains(bytes(renderer.render(inc, 0)), bytes(accents[c])));
        }
    }

    function test_editionOutOfRangeReverts() public {
        Incident memory inc = registry.get(0);
        vm.expectRevert(bytes("edition"));
        renderer.render(inc, 8);
    }

    function test_footerPrefixBitcoinVsEvm() public view {
        Incident memory btc = registry.get(0); // Mt. Gox, chain id 0
        assertEq(btc.chainId, 0);
        assertTrue(_contains(bytes(renderer.render(btc, 0)), bytes("&gt; e67a0550...16850114</text>")));
        Incident memory eth = registry.get(1); // The DAO
        assertTrue(_contains(bytes(renderer.render(eth, 0)), bytes("&gt; 0x0ec3f248...5263790b</text>")));
        assertTrue(_contains(bytes(renderer.render(eth, 0)), bytes(">2016</text>")));
    }

    function test_deterministic() public {
        for (uint256 i; i < 32; i += 5) {
            Incident memory inc = registry.get(i);
            for (uint8 e; e < 8; e += 3) {
                assertEq(keccak256(bytes(renderer.render(inc, e))), keccak256(bytes(renderer.render(inc, e))));
            }
        }
        Renderer other = new Renderer();
        assertEq(renderer.render(registry.get(7), 4), other.render(registry.get(7), 4));
        assertEq(nft.tokenURI(0), nft.tokenURI(0));
    }

    function test_editionsShareFractureAndDifferInGlyphs() public view {
        for (uint256 i; i < 32; ++i) {
            Incident memory inc = registry.get(i);
            string memory a = renderer.render(inc, 0);
            string memory b = renderer.render(inc, 1);
            assertTrue(keccak256(bytes(a)) != keccak256(bytes(b)));
            assertEq(_fracture(bytes(a)), _fracture(bytes(b)));
        }
    }

    function testFuzz_renderAnyRecordIsWellFormed(
        bytes32 h,
        uint16 year,
        uint8 class,
        uint8 tier,
        uint32 chainId,
        uint8 e
    ) public view {
        Incident memory inc = Incident(h, year, class, tier, chainId, "Fuzz");
        bytes memory svg = bytes(renderer.render(inc, e % 8));
        assertLt(svg.length, 12_000);
        _assertWellFormed(svg);
    }

    /// All 256 ids: valid JSON, expected fields, well-formed SVG under 12 KB,
    /// nothing external, and a response size and gas cost an eth_call can serve.
    function test_all256TokenURIs() public {
        mintOut();
        uint256 maxUri;
        uint256 maxSvg;
        uint256 maxGas;
        for (uint256 id; id < 256; ++id) {
            uint256 g = gasleft();
            string memory uri = nft.tokenURI(id);
            g -= gasleft();
            if (g > maxGas) maxGas = g;
            bytes memory u = bytes(uri);
            if (u.length > maxUri) maxUri = u.length;
            assertTrue(_startsWith(u, "data:application/json;base64,"));
            string memory json = string(_b64decode(_slice(u, 29, u.length)));

            Incident memory inc = registry.get(id / 8);
            assertEq(vm.parseJsonString(json, ".name"), string.concat("POSTMORTEM #", vm.toString(id), ": ", inc.label));
            assertGt(bytes(vm.parseJsonString(json, ".description")).length, 0);
            assertEq(vm.parseJsonString(json, ".attributes[0].trait_type"), "Incident");
            assertEq(vm.parseJsonString(json, ".attributes[0].value"), inc.label);
            assertEq(vm.parseJsonString(json, ".attributes[1].value"), vm.toString(uint256(inc.year)));
            assertEq(vm.parseJsonString(json, ".attributes[2].value"), renderer.className(inc.vulnClass));
            assertEq(vm.parseJsonString(json, ".attributes[3].value"), vm.toString(uint256(inc.lossTier)));
            assertEq(vm.parseJsonString(json, ".attributes[4].value"), nft.chainName(inc.chainId));
            assertEq(vm.parseJsonString(json, ".attributes[5].trait_type"), "Edition");
            assertEq(vm.parseJsonString(json, ".attributes[5].value"), vm.toString(id % 8 + 1));

            bytes memory img = bytes(vm.parseJsonString(json, ".image"));
            assertTrue(_startsWith(img, "data:image/svg+xml;base64,"));
            bytes memory svg = _b64decode(_slice(img, 26, img.length));
            if (svg.length > maxSvg) maxSvg = svg.length;
            assertEq(keccak256(svg), keccak256(bytes(renderer.render(inc, uint8(id % 8)))));
            assertLt(svg.length, 12_000, "SVG over 12 KB");
            assertTrue(_startsWith(svg, '<svg xmlns="http://www.w3.org/2000/svg"'));
            assertFalse(_contains(svg, "<script"));
            assertFalse(_contains(svg, "<image"));
            assertFalse(_contains(svg, "font-face"));
            assertFalse(_contains(svg, "http://") && _count(svg, "http") > 1); // only the xmlns
            assertFalse(_contains(svg, "https://"));
            _assertWellFormed(svg);
        }
        emit log_named_uint("largest SVG (bytes)", maxSvg);
        emit log_named_uint("largest tokenURI (bytes)", maxUri);
        emit log_named_uint("max tokenURI gas", maxGas);
        assertLt(maxUri, 24_000, "tokenURI response too large");
        assertLt(maxGas, 10_000_000, "tokenURI too expensive for a default eth_call");
    }

    // ---------------------------------------------------------------- helpers

    function _fracture(bytes memory svg) private pure returns (bytes32) {
        // from the last '<path d="' (the break line) to the end of the document: line + footer
        uint256 at;
        bytes memory k = '<path d="';
        for (uint256 i; i + k.length <= svg.length; ++i) {
            if (_matchAt(svg, k, i)) at = i;
        }
        return keccak256(_slice(svg, at, svg.length));
    }

    /// Minimal XML check: every tag closes in order, attributes are quoted, no stray '<' or '&'.
    function _assertWellFormed(bytes memory s) private pure {
        bytes32[] memory stack = new bytes32[](16);
        uint256 depth;
        uint256 i;
        uint256 roots;
        while (i < s.length) {
            if (s[i] == "&") {
                uint256 j = i + 1;
                while (j < s.length && s[j] != ";") ++j;
                require(j < s.length && j - i <= 8, "bad entity");
                i = j + 1;
            } else if (s[i] == "<") {
                uint256 j = i + 1;
                bool closing = s[j] == "/";
                if (closing) ++j;
                uint256 nameStart = j;
                while (s[j] != " " && s[j] != ">" && s[j] != "/") ++j;
                require(j > nameStart, "empty tag name");
                bytes32 name = keccak256(_slice(s, nameStart, j));
                uint256 quotes;
                while (s[j] != ">") {
                    if (s[j] == '"') ++quotes;
                    require(s[j] != "<", "'<' inside tag");
                    ++j;
                }
                require(quotes % 2 == 0, "unbalanced quotes");
                if (closing) {
                    require(depth > 0 && stack[depth - 1] == name, "mismatched close");
                    --depth;
                } else if (s[j - 1] != "/") {
                    if (depth == 0) ++roots;
                    stack[depth++] = name;
                }
                i = j + 1;
            } else {
                require(s[i] != ">" && depth > 0, "text outside root");
                ++i;
            }
        }
        require(depth == 0 && roots == 1, "unclosed or multiple roots");
    }

    function _slice(bytes memory b, uint256 from, uint256 to) private pure returns (bytes memory out) {
        out = new bytes(to - from);
        for (uint256 i = from; i < to; ++i) {
            out[i - from] = b[i];
        }
    }

    function _matchAt(bytes memory b, bytes memory k, uint256 at) private pure returns (bool) {
        if (at + k.length > b.length) return false;
        for (uint256 i; i < k.length; ++i) {
            if (b[at + i] != k[i]) return false;
        }
        return true;
    }

    function _startsWith(bytes memory b, bytes memory k) private pure returns (bool) {
        return _matchAt(b, k, 0);
    }

    function _count(bytes memory b, bytes memory k) private pure returns (uint256 n) {
        for (uint256 i; i + k.length <= b.length; ++i) {
            if (b[i] == k[0] && _matchAt(b, k, i)) ++n;
        }
    }

    function _contains(bytes memory b, bytes memory k) private pure returns (bool) {
        return _count(b, k) > 0;
    }

    function _b64decode(bytes memory data) private pure returns (bytes memory out) {
        require(data.length % 4 == 0, "b64 length");
        uint256 pad;
        if (data.length > 0 && data[data.length - 1] == "=") ++pad;
        if (data.length > 1 && data[data.length - 2] == "=") ++pad;
        out = new bytes(data.length / 4 * 3 - pad);
        uint256 o;
        for (uint256 i; i < data.length; i += 4) {
            uint256 n = (_b64(data[i]) << 18) | (_b64(data[i + 1]) << 12) | (_b64(data[i + 2]) << 6) | _b64(data[i + 3]);
            if (o < out.length) out[o++] = bytes1(uint8(n >> 16));
            if (o < out.length) out[o++] = bytes1(uint8(n >> 8));
            if (o < out.length) out[o++] = bytes1(uint8(n));
        }
    }

    function _b64(bytes1 c) private pure returns (uint256) {
        uint8 x = uint8(c);
        if (x >= 65 && x <= 90) return x - 65;
        if (x >= 97 && x <= 122) return x - 71;
        if (x >= 48 && x <= 57) return x + 4;
        if (x == 43) return 62;
        if (x == 47) return 63;
        if (x == 61) return 0;
        revert("b64 char");
    }
}
