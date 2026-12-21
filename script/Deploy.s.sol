// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console2} from "forge-std/Script.sol";
import {IncidentRegistry} from "../src/IncidentRegistry.sol";
import {Renderer} from "../src/Renderer.sol";
import {Postmortem} from "../src/Postmortem.sol";
import {IncidentData} from "../src/IncidentData.sol";

/// @notice Deploys the registry, seeds and locks it, deploys the renderer and
/// the token, and (unless LOCK=false) locks the token so minting opens.
/// The broadcasting wallet becomes the owner of both contracts and receives
/// the reserve. The token's owner can later be changed in two steps
/// (`transferOwnership`, then `acceptOwnership` from the new address), also after lock.
/// `token.lock()` refuses a renderer that is not a contract or returns nothing for
/// incident 0. See docs/RUNBOOK.md.
///
/// Environment:
///   TOKEN_NAME    default "POSTMORTEM"              // OWNER DECISION. 1-64 printable ASCII,
///   TOKEN_SYMBOL  default "PMRT"                    // OWNER DECISION  none of " \ < > & (the constructor reverts)
///   PRICE_WEI     required, mint price in wei       // OWNER DECISION
///   RESERVE_IDS   comma-separated token ids, at most 208, default none  // OWNER DECISION
///   LOCK          default true. false leaves the token unlocked so price and
///                 renderer can still be changed; minting stays closed until lock().
contract Deploy is Script {
    function run() external {
        string memory name = vm.envOr("TOKEN_NAME", string("POSTMORTEM"));
        string memory symbol = vm.envOr("TOKEN_SYMBOL", string("PMRT"));
        uint256 price = vm.envUint("PRICE_WEI");
        uint256[] memory reserve = vm.envOr("RESERVE_IDS", ",", new uint256[](0));
        bool lockNow = vm.envOr("LOCK", true);

        vm.startBroadcast();
        (, address deployer,) = vm.readCallers();

        IncidentRegistry registry = new IncidentRegistry(deployer);
        for (uint256 k; k < IncidentData.BATCHES; ++k) {
            registry.seed(IncidentData.batch(k));
        }
        registry.lock();

        Renderer renderer = new Renderer();
        Postmortem token = new Postmortem(name, symbol, deployer, registry, price, reserve);
        token.setRenderer(renderer);
        if (lockNow) token.lock();
        vm.stopBroadcast();

        require(registry.count() == 256 && registry.locked(), "registry");
        require(token.totalSupply() == reserve.length, "reserve");
        require(token.owner() == deployer && token.pendingOwner() == address(0), "owner");
        console2.log("owner     ", deployer);
        console2.log("registry  ", address(registry));
        console2.log("renderer  ", address(renderer));
        console2.log("token     ", address(token));
        console2.log("price wei ", price);
        console2.log("reserved  ", reserve.length);
        console2.log("locked    ", token.locked());
        console2.log("cover     ", token.COVER());
    }
}
