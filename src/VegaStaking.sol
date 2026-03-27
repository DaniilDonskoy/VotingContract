// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./VVToken.sol";

contract VegaStaking is Ownable {
    VVToken public immutable vvToken;
    uint256 public constant SCALE = 1e18;
    uint256 public constant UNIT = 365 days;

    struct StakeInfo {
        uint256 amount;
        uint256 expiry;
    }

    mapping(address => StakeInfo[]) public userStakes;

    event Staked(address indexed user, uint256 amount, uint256 expiry);
    event Unstaked(address indexed user, uint256 amount);

    constructor(address _vvToken) Ownable(msg.sender) {
        vvToken = VVToken(_vvToken);
    }

    function stake(uint256 amount, uint256 dInitialScaled) external {
        require(amount > 0, "amount > 0");
        require(dInitialScaled >= SCALE && dInitialScaled <= 4 * SCALE, "D must be in [1,4]");

        vvToken.transferFrom(msg.sender, address(this), amount);

        uint256 lockSeconds = (dInitialScaled * UNIT) / SCALE;
        uint256 expiry = block.timestamp + lockSeconds;

        userStakes[msg.sender].push(StakeInfo({amount: amount, expiry: expiry}));
        emit Staked(msg.sender, amount, expiry);
    }

    function unstake(uint256 index) external {
        StakeInfo[] storage stakes = userStakes[msg.sender];
        require(index < stakes.length, "invalid index");
        StakeInfo storage s = stakes[index];
        require(block.timestamp >= s.expiry, "not expired yet");

        uint256 amount = s.amount;
        stakes[index] = stakes[stakes.length - 1];
        stakes.pop();

        vvToken.transfer(msg.sender, amount);
        emit Unstaked(msg.sender, amount);
    }

    function getVotingPower(address user) external view returns (uint256 vp) {
        StakeInfo[] storage stakes = userStakes[user];
        for (uint256 i = 0; i < stakes.length; i++) {
            StakeInfo storage s = stakes[i];
            if (block.timestamp >= s.expiry) continue;

            uint256 remainSec = s.expiry - block.timestamp;
            uint256 dRemScaled = (remainSec * SCALE) / UNIT;

            uint256 dRemSqScaled = (dRemScaled * dRemScaled) / SCALE;
            uint256 contrib = (dRemSqScaled * s.amount) / SCALE;
            vp += contrib;
        }
    }
}