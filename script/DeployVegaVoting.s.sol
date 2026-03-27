// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Script.sol";
import "../src/VVToken.sol";
import "../src/VegaStaking.sol";
import "../src/VegaVoteNFT.sol";
import "../src/VegaVoting.sol";

contract DeployVegaVoting is Script {
    function run() external {
        vm.startBroadcast();

        VVToken vv = new VVToken();
        VegaStaking staking = new VegaStaking(address(vv));
        VegaVoteNFT nft = new VegaVoteNFT();
        VegaVoting voting = new VegaVoting(address(staking), address(nft));

        nft.transferOwnership(address(voting));

        console.log("VVToken:", address(vv));
        console.log("VegaStaking:", address(staking));
        console.log("VegaVoteNFT:", address(nft));
        console.log("VegaVoting:", address(voting));

        vm.stopBroadcast();
    }
}