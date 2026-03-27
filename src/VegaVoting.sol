// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./VegaStaking.sol";
import "./VegaVoteNFT.sol";

contract VegaVoting is Ownable {
    VegaStaking public immutable staking;
    VegaVoteNFT public immutable nft;

    struct Voting {
        bytes32 id;
        uint256 deadline;
        uint256 votingPowerThreshold;
        string description;
        bool finalized;
        uint256 yesVotes;
        uint256 noVotes;
    }

    mapping(bytes32 => Voting) public votings;
    mapping(bytes32 => mapping(address => bool)) public hasVoted;

    event VoteCreated(bytes32 indexed id, uint256 deadline, uint256 threshold, string description);
    event Voted(bytes32 indexed id, address voter, bool support, uint256 votingPower);
    event VoteFinalized(bytes32 indexed id, uint256 yesVotes, uint256 noVotes, bool passed);

    constructor(address _staking, address _nft) Ownable(msg.sender) {
        staking = VegaStaking(_staking);
        nft = VegaVoteNFT(_nft);
    }

    function createVote(
        bytes32 id,
        uint256 deadline,
        uint256 votingPowerThreshold,
        string calldata description
    ) external onlyOwner {
        require(votings[id].id == bytes32(0), "ID already exists");
        require(deadline > block.timestamp, "deadline in past");

        votings[id] = Voting({
            id: id,
            deadline: deadline,
            votingPowerThreshold: votingPowerThreshold,
            description: description,
            finalized: false,
            yesVotes: 0,
            noVotes: 0
        });

        emit VoteCreated(id, deadline, votingPowerThreshold, description);
    }

    function castVote(bytes32 voteId, bool support) external {
        Voting storage v = votings[voteId];
        require(v.id != bytes32(0), "vote does not exist");
        require(!v.finalized, "already finalized");
        require(block.timestamp < v.deadline, "deadline passed");
        require(!hasVoted[voteId][msg.sender], "already voted");

        uint256 userVP = staking.getVotingPower(msg.sender);
        require(userVP > 0, "no voting power");

        hasVoted[voteId][msg.sender] = true;

        if (support) v.yesVotes += userVP;
        else v.noVotes += userVP;

        emit Voted(voteId, msg.sender, support, userVP);

        if (v.yesVotes >= v.votingPowerThreshold) {
            _finalizeVote(voteId);
        }
    }

    function finalizeVote(bytes32 voteId) external {
        Voting storage v = votings[voteId];
        require(v.id != bytes32(0), "vote does not exist");
        require(!v.finalized, "already finalized");
        require(
            block.timestamp >= v.deadline || v.yesVotes >= v.votingPowerThreshold,
            "cannot finalize yet"
        );
        _finalizeVote(voteId);
    }

    function _finalizeVote(bytes32 voteId) internal {
        Voting storage v = votings[voteId];
        v.finalized = true;
        bool passed = v.yesVotes >= v.votingPowerThreshold;

        emit VoteFinalized(voteId, v.yesVotes, v.noVotes, passed);

        nft.mint(owner(), voteId, v.yesVotes, v.noVotes, v.description);
    }
}