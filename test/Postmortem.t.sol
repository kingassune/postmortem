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

/// @dev Measures a call from a fresh frame, the way an eth_call runs it, so the caller's own
/// memory growth over a long test loop is not counted. Returns the gas and the SHA-256 of the art.
contract GasProbe {
    function render(IRenderer r, Incident calldata inc, uint8 edition) external view returns (uint256 g, bytes32 d) {
        g = gasleft();
        string memory svg = r.render(inc, edition);
        g -= gasleft();
        d = sha256(bytes(svg));
    }

    function tokenURI(Postmortem p, uint256 id) external view returns (uint256 g, uint256 len) {
        g = gasleft();
        string memory uri = p.tokenURI(id);
        g -= gasleft();
        len = bytes(uri).length;
    }
}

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

    function seedAll() internal {
        for (uint256 k; k < IncidentData.BATCHES; ++k) {
            registry.seed(IncidentData.batch(k));
        }
    }

    function seedAndLock() internal {
        vm.startPrank(owner);
        seedAll();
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
        for (uint256 i; nft.totalSupply() < 2048; ++i) {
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
        vm.recordLogs();
        vm.startPrank(owner);
        seedAll();
        vm.stopPrank();
        assertEq(vm.getRecordedLogs().length, 256);
        assertEq(registry.count(), 256);
        for (uint256 k; k < IncidentData.BATCHES; ++k) {
            Incident[] memory b = IncidentData.batch(k);
            for (uint256 i; i < b.length; ++i) {
                Incident memory r = registry.get(k * b.length + i);
                assertEq(r.txHash, b[i].txHash);
                assertEq(r.label, b[i].label);
                assertEq(r.year, b[i].year);
                assertEq(r.chainId, b[i].chainId);
            }
        }
    }

    function test_cannotLockUntilFull() public {
        vm.startPrank(owner);
        for (uint256 k; k + 1 < IncidentData.BATCHES; ++k) {
            registry.seed(IncidentData.batch(k));
        }
        vm.expectRevert(IncidentRegistry.NotFull.selector);
        registry.lock();
        registry.seed(IncidentData.batch(IncidentData.BATCHES - 1));
        registry.lock();
        vm.stopPrank();
        assertTrue(registry.locked());
    }

    function test_onlyOwnerSeedsAndLocks() public {
        Incident[] memory all = IncidentData.batch(0);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, address(this)));
        registry.seed(all);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, address(this)));
        registry.lock();
    }

    function test_cannotExceed256() public {
        Incident[] memory one = new Incident[](1);
        one[0] = Incident(keccak256("extra"), 2020, 0, 1, 1, "Extra");
        vm.startPrank(owner);
        seedAll();
        vm.expectRevert(IncidentRegistry.TooMany.selector);
        registry.seed(one);
    }

    function test_afterLockSeedAndLockRevert() public {
        Incident[] memory one = new Incident[](1);
        one[0] = Incident(keccak256("extra"), 2020, 0, 1, 1, "Extra");
        vm.startPrank(owner);
        seedAll();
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
        assertEq(nft.reserved(), 26);
        assertEq(nft.totalSupply(), 26);
        assertEq(nft.balanceOf(owner), 26);
        uint256[] memory ids = reserveIds();
        for (uint256 i; i < 26; ++i) {
            assertEq(nft.ownerOf(ids[i]), owner);
        }
    }

    function test_constructorRejectsBadReserve() public {
        uint256[] memory tooMany = new uint256[](209);
        vm.expectRevert(Postmortem.BadReserve.selector);
        new Postmortem("P", "P", owner, registry, PRICE, tooMany);
        uint256[] memory ids = reserveIds();
        ids[3] = 2048;
        vm.expectRevert(Postmortem.BadReserve.selector);
        new Postmortem("P", "P", owner, registry, PRICE, ids);
        ids[3] = ids[4];
        vm.expectRevert();
        new Postmortem("P", "P", owner, registry, PRICE, ids);
    }

    function test_reserveUpToMaxAndNone() public {
        uint256[] memory max = new uint256[](208);
        for (uint256 i; i < 208; ++i) {
            max[i] = 2047 - i;
        }
        Postmortem a = new Postmortem("P", "P", owner, registry, PRICE, max);
        assertEq(a.reserved(), 208);
        assertEq(a.totalSupply(), 208);
        assertEq(a.ownerOf(2047), owner);
        Postmortem b = new Postmortem("P", "P", owner, registry, PRICE, new uint256[](0));
        assertEq(b.totalSupply(), 0);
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
        assertEq(nft.totalSupply(), 2048);
        for (uint256 id; id < 2048; ++id) {
            assertTrue(nft.ownerOf(id) != address(0));
        }
        vm.prank(buyer(9999));
        vm.expectRevert(Postmortem.SoldOut.selector);
        nft.mint{value: PRICE}(1);
        assertEq(address(nft).balance, 2022 * PRICE);
    }

    function test_lastTokenCannotBeOversold() public {
        seedAndLock();
        for (uint256 i; nft.totalSupply() < 2046; ++i) {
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
    /// @dev SHA-256 of the reference artwork per token id, written by tools/gen_art_vectors.js
    /// from art/reference/rawglitch.js and incidents/verified.json.
    string constant VECTORS = "test/vectors/art-digests.json";

    function setUp() public {
        deploy();
        seedAndLock();
    }

    function _referenceDigests() private view returns (bytes32[] memory d) {
        d = vm.parseJsonBytes32Array(vm.readFile(VECTORS), ".digests");
        assertEq(d.length, 2048, "digest file must cover every token id");
    }

    /// The acceptance test for the art: for all 256 incidents x 8 editions the contract returns
    /// byte-for-byte what the JavaScript reference returns (compared by SHA-256). Also reports
    /// the gas of render and tokenURI as an eth_call would see them.
    function test_artMatchesReference_all2048() public {
        bytes32[] memory want = _referenceDigests();
        mintOut();
        GasProbe probe = new GasProbe();
        uint256[] memory rg = new uint256[](2048);
        uint256[] memory ug = new uint256[](2048);
        uint256 same;
        uint256 maxUri;
        for (uint256 id; id < 2048; ++id) {
            bytes32 got;
            (rg[id], got) = probe.render(renderer, registry.get(id / 8), uint8(id % 8));
            if (got == want[id]) ++same;
            else emit log_named_uint("art differs from the reference for token", id);
            uint256 len;
            (ug[id], len) = probe.tokenURI(nft, id);
            if (len > maxUri) maxUri = len;
        }
        emit log_named_uint("byte-identical to the reference (of 2048)", same);
        emit log_named_uint("largest tokenURI (bytes)", maxUri);
        assertEq(same, 2048, "renderer does not match art/reference/rawglitch.js");
        assertLt(_reportGas("render", rg), 15_000_000, "render too expensive");
        assertLt(_reportGas("tokenURI", ug), 15_000_000, "tokenURI too expensive");
    }

    function _reportGas(string memory what, uint256[] memory g) private returns (uint256 max) {
        g = vm.sort(g);
        max = g[g.length - 1];
        emit log_named_uint(string.concat(what, " gas, median"), g[g.length / 2]);
        emit log_named_uint(string.concat(what, " gas, max"), max);
    }

    function test_readingNames() public view {
        string[8] memory names =
            ["Integrity", "Anomaly", "Fracture", "Absence", "Residue", "Echo", "Reconstruction", "Memory"];
        string[8] memory printed = [
            "INTEGRITY 1/8",
            "ANOMALY 2/8",
            "FRACTURE 3/8",
            "ABSENCE 4/8",
            "RESIDUE 5/8",
            "ECHO 6/8",
            "RECONSTRUCTION 7/8",
            "MEMORY 8/8"
        ];
        Incident memory inc = registry.get(17);
        for (uint8 e; e < 8; ++e) {
            assertEq(nft.readingName(e), names[e]);
            // the art prints the same word, in capitals, with the edition number
            assertTrue(
                _contains(
                    bytes(renderer.render(inc, e)),
                    bytes(string.concat('<text class="n" x="48" y="1034">', printed[e], "</text>"))
                )
            );
        }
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
        assertEq(nft.chainName(250), "Fantom");
        assertEq(nft.chainName(146), "Sonic");
        assertEq(nft.chainName(100), "Gnosis");
        assertEq(nft.chainName(25), "Cronos");
        assertEq(nft.chainName(30), "Rootstock");
        assertEq(nft.chainName(122), "Fuse");
        assertEq(nft.chainName(239), "TAC");
        assertEq(nft.chainName(295), "Hedera");
        assertEq(nft.chainName(324), "zkSync Era");
        assertEq(nft.chainName(369), "PulseChain");
        assertEq(nft.chainName(33139), "ApeChain");
        assertEq(nft.chainName(34443), "Mode");
        assertEq(nft.chainName(59144), "Linea");
        assertEq(nft.chainName(999), "Chain 999");
    }

    function test_classNames() public view {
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
        for (uint8 c; c < 8; ++c) {
            assertEq(renderer.className(c), names[c]);
        }
    }

    /// The art is drawn from the hash, the year and the chain id only. Class, tier and label
    /// are metadata attributes and must not change a single byte of the image.
    function testFuzz_artIgnoresClassTierAndLabel(Incident memory inc, uint8 e) public view {
        e = e % 8;
        string memory a = renderer.render(inc, e);
        inc.vulnClass = uint8(~inc.vulnClass);
        inc.lossTier = uint8(~inc.lossTier);
        inc.label = "Another label";
        assertEq(a, renderer.render(inc, e));
    }

    function test_editionOutOfRangeReverts() public {
        Incident memory inc = registry.get(0);
        vm.expectRevert(bytes("edition"));
        renderer.render(inc, 8);
    }

    function test_footerPrefixBitcoinVsEvm() public view {
        Incident memory btc = registry.get(0); // Mt. Gox, chain id 0
        assertEq(btc.chainId, 0);
        assertEq(btc.label, "Mt. Gox (March 2011)");
        bytes memory a = bytes(renderer.render(btc, 0));
        // the footer prints the whole id, lowercase, and the art prints the year
        assertTrue(
            _contains(
                a,
                bytes(
                    '<text class="n" x="48" y="1062">e67a0550848b7932d7796aeea16ab0e48a5cfe81c4e8cca2c5b03e0416850114</text>'
                )
            )
        );
        assertFalse(_contains(a, bytes(">0x")));
        assertEq(_count(a, bytes(">2011</text>")), 1);
        uint256 n;
        for (uint256 i; i < 256; ++i) {
            Incident memory inc = registry.get(i);
            bytes memory svg = bytes(renderer.render(inc, 0));
            bytes memory hexId = _slice(bytes(vm.toString(inc.txHash)), 2, 66); // lowercase, no prefix
            assertEq(_count(svg, bytes.concat('y="1062">0x', hexId, "</text></svg>")), inc.chainId != 0 ? 1 : 0);
            assertEq(_count(svg, bytes.concat('y="1062">', hexId, "</text></svg>")), inc.chainId == 0 ? 1 : 0);
            assertEq(_count(svg, bytes.concat(">", bytes(vm.toString(uint256(inc.year))), "</text>")), 1);
            if (inc.chainId == 0) ++n;
        }
        assertGt(n, 1);
    }

    function test_deterministic() public {
        for (uint256 i; i < 256; i += 37) {
            Incident memory inc = registry.get(i);
            for (uint8 e; e < 8; e += 3) {
                assertEq(keccak256(bytes(renderer.render(inc, e))), keccak256(bytes(renderer.render(inc, e))));
            }
        }
        Renderer other = new Renderer();
        assertEq(renderer.render(registry.get(7), 4), other.render(registry.get(7), 4));
        assertEq(nft.tokenURI(0), nft.tokenURI(0));
    }

    /// All 8 editions of an incident carry the same fracture line and the same field rotation,
    /// and no two of them are the same image.
    function test_editionsShareFractureAndDiffer() public view {
        for (uint256 i; i < 256; ++i) {
            Incident memory inc = registry.get(i);
            bytes32[8] memory whole;
            bytes32 fracture;
            bytes32 rotation;
            for (uint8 e; e < 8; ++e) {
                bytes memory svg = bytes(renderer.render(inc, e));
                whole[e] = keccak256(svg);
                for (uint8 k; k < e; ++k) {
                    assertTrue(whole[k] != whole[e], "two editions are identical");
                }
                bytes32 f = keccak256(_element(svg, '<path class="f" d="'));
                bytes32 r = keccak256(_element(svg, '<g transform="rotate('));
                if (e == 0) (fracture, rotation) = (f, r);
                assertEq(f, fracture, "fracture differs between editions");
                assertEq(r, rotation, "rotation differs between editions");
            }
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
        _assertSelfContained(svg);
    }

    /// Every one of the 2,048 ids, in 8 slices to bound memory: valid JSON, expected
    /// fields, well-formed SVG under 12 KB, nothing external, and a response size
    /// and gas cost an eth_call can serve.
    function test_tokenURIs_0000_0255() public {
        _checkRange(0, 256);
    }

    function test_tokenURIs_0256_0511() public {
        _checkRange(256, 512);
    }

    function test_tokenURIs_0512_0767() public {
        _checkRange(512, 768);
    }

    function test_tokenURIs_0768_1023() public {
        _checkRange(768, 1024);
    }

    function test_tokenURIs_1024_1279() public {
        _checkRange(1024, 1280);
    }

    function test_tokenURIs_1280_1535() public {
        _checkRange(1280, 1536);
    }

    function test_tokenURIs_1536_1791() public {
        _checkRange(1536, 1792);
    }

    function test_tokenURIs_1792_2047() public {
        _checkRange(1792, 2048);
    }

    function _checkRange(uint256 from, uint256 to) private {
        bytes32[] memory want = _referenceDigests();
        mintOut();
        uint256 maxUri;
        uint256 maxSvg;
        uint256 maxGas;
        for (uint256 id = from; id < to; ++id) {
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
            assertEq(vm.parseJsonString(json, ".attributes[6].trait_type"), "Reading");
            assertEq(vm.parseJsonString(json, ".attributes[6].value"), nft.readingName(id % 8));

            bytes memory img = bytes(vm.parseJsonString(json, ".image"));
            assertTrue(_startsWith(img, "data:image/svg+xml;base64,"));
            bytes memory svg = _b64decode(_slice(img, 26, img.length));
            if (svg.length > maxSvg) maxSvg = svg.length;
            assertEq(keccak256(svg), keccak256(bytes(renderer.render(inc, uint8(id % 8)))));
            assertEq(sha256(svg), want[id], "embedded image is not the reference artwork");
            assertLt(svg.length, 12_000, "SVG over 12 KB");
            _assertSelfContained(svg);
            _assertWellFormed(svg);
        }
        emit log_named_uint("largest SVG (bytes)", maxSvg);
        emit log_named_uint("largest tokenURI (bytes)", maxUri);
        emit log_named_uint("max tokenURI gas", maxGas);
        assertLt(maxUri, 24_000, "tokenURI response too large");
        assertLt(maxGas, 10_000_000, "tokenURI too expensive for a default eth_call");
    }

    // ---------------------------------------------------------------- helpers

    /// The one element that starts with `open`, up to and including its closing '>'.
    function _element(bytes memory svg, bytes memory open) private pure returns (bytes memory) {
        require(_count(svg, open) == 1, "element not found exactly once");
        uint256 at;
        while (!_matchAt(svg, open, at)) ++at;
        uint256 end = at;
        while (svg[end] != ">") ++end;
        return _slice(svg, at, end + 1);
    }

    /// Nothing in the image can load, link to or run anything outside the image itself.
    /// The art does use <style>, <filter>, <animate> and <use>; what is checked is that every
    /// reference they make is to an id inside the same document.
    function _assertSelfContained(bytes memory svg) private pure {
        // the only URL is the SVG namespace declaration on the root element
        assertTrue(_startsWith(svg, '<svg xmlns="http://www.w3.org/2000/svg" '));
        assertEq(_count(svg, "http"), 1, "URL other than the SVG namespace");
        assertEq(_count(svg, "//"), 1, "URL other than the SVG namespace");
        assertEq(_count(svg, "xmlns"), 1, "extra namespace");
        // no element or CSS rule that can pull in or run outside content
        string[13] memory banned = [
            "<script",
            "<image",
            "<foreignObject",
            "<iframe",
            "<a ",
            "<!",
            "<?",
            "font-face",
            "@import",
            "javascript:",
            "data:",
            "xlink",
            " on" // event handler attributes: onload, onclick, ...
        ];
        for (uint256 i; i < banned.length; ++i) {
            assertEq(_count(svg, bytes(banned[i])), 0, banned[i]);
        }
        // every href and every url() points at an id in this document
        assertEq(_count(svg, 'href="'), _count(svg, 'href="#'), "href leaves the document");
        assertEq(_count(svg, "url("), _count(svg, "url(#"), "url() leaves the document");
        assertEq(_count(svg, "src="), 0, "src attribute");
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
