// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract VegaVoteNFT is ERC721, Ownable {
    uint256 private _nextTokenId;

    struct VoteResult {
        bytes32 voteId;
        uint256 yesVotes;
        uint256 noVotes;
        string description;
    }

    mapping(uint256 => VoteResult) public voteResults;

    constructor() ERC721("Vega Vote Result", "VVR") Ownable(msg.sender) {}

    function mint(
        address to,
        bytes32 voteId,
        uint256 yes,
        uint256 no,
        string calldata description
    ) external onlyOwner {
        uint256 tokenId = _nextTokenId++;
        _safeMint(to, tokenId);
        voteResults[tokenId] = VoteResult(voteId, yes, no, description);
    }
}