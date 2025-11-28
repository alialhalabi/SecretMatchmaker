// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {FHE, euint32, ebool, externalEuint32} from "@fhevm/solidity/lib/FHE.sol";
import {SepoliaConfig} from "@fhevm/solidity/config/ZamaConfig.sol";

/// @title SecretMatchmaker - confidential matchmaker for hackathon teams
/// @notice Confidentially register encrypted skill bitmask + interest category,
///         compute pairwise matches (encrypted booleans) and manage access.
/// @dev Design choices:
///      - skills: euint32 bitmask (each bit = skill flag).
///      - interest: euint32 (small enum/category; e.g., backend=1, frontend=2, ml=4, etc.)
///      - Match = (has at least one common skill) AND (same interest category)
///      - Uses externalEuint32 inputs; callers must provide proofs/attestations.
///      - Heavy or large batch work can be split with computeMatchesForRange(...).
contract SecretMatchmakingSecretMatchmaker is ZamaEthereumConfig {
    address public owner;

    // storage of encrypted handles (handles are symbolic bytes32 wrappers)
    mapping(address => euint32) private _skills;       // encrypted skill bitmask
    mapping(address => euint32) private _interest;     // encrypted interest category
    mapping(address => bool) private _registered;
    address[] private _participants;

    // pairwise encrypted match results:
    // store as mapping from keccak(addrA, addrB) -> ebool
    mapping(bytes32 => ebool) private _matches;
    mapping(bytes32 => bool) private _matchExists;

    event ParticipantRegistered(address indexed participant);
    event MatchComputed(address indexed a, address indexed b);
    event MatchPublished(address indexed a, address indexed b);

    modifier onlyOwner() {
        require(msg.sender == owner, "not owner");
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    /// @notice Register yourself (or register someone) with encrypted skill bitmask and interest
    /// @param externalSkills externalEuint32 handle plus coprocessor attestation bytes provided offchain
    /// @param externalInterest externalEuint32 handle (small enum/category)
    /// @param attestation bytes calldata (the attestation returned by Gateway/coprocessors)
    /// @dev If registering on behalf of another address, use `registerOnBehalf` (not implemented here for simplicity).
    function registerParticipant(
        externalEuint32 externalSkills,
        externalEuint32 externalInterest,
        bytes calldata attestation
    ) external {
        // convert external handles -> local handles (verifies attestation)
        euint32 skillsHandle = FHE.fromExternal(externalSkills, attestation);
        euint32 interestHandle = FHE.fromExternal(externalInterest, attestation);

        address participant = msg.sender;
        require(!_registered[participant], "already registered");

        // store encrypted handles
        _skills[participant] = skillsHandle;
        _interest[participant] = interestHandle;
        _registered[participant] = true;
        _participants.push(participant);

        // grant access: contract itself and the participant (so they can ask for decryption later)
        FHE.allowThis(skillsHandle);
        FHE.allow(skillsHandle, participant);

        FHE.allowThis(interestHandle);
        FHE.allow(interestHandle, participant);

        emit ParticipantRegistered(participant);
    }

    /// @notice Check whether an address is registered
    function isRegistered(address a) external view returns (bool) {
        return _registered[a];
    }

    /// @notice Number of registered participants
    function participantCount() external view returns (uint256) {
        return _participants.length;
    }

    /// @notice Get participant by index
    function participantByIndex(uint256 idx) external view returns (address) {
        require(idx < _participants.length, "invalid index");
        return _participants[idx];
    }

    /// @dev Creates canonical key for unordered pair (a,b) -> bytes32
    function _pairKey(address a, address b) internal pure returns (bytes32) {
        // canonical ordering to make key symmetric
        if (a < b) {
            return keccak256(abi.encodePacked(a, b));
        } else {
            return keccak256(abi.encodePacked(b, a));
        }
    }

    /// @notice Compute encrypted match between two registered participants and store it
    /// @param a first participant address
    /// @param b second participant address
    /// @dev The match rule implemented: hasCommonSkill AND sameInterest
    ///      hasCommonSkill := ( (skills[a] & skills[b]) != 0 )
    ///      sameInterest := (interest[a] == interest[b])
    function computeMatch(address a, address b) public {
        require(_registered[a], "a not registered");
        require(_registered[b], "b not registered");
        require(a != b, "same participant");

        euint32 skillsA = _skills[a];
        euint32 skillsB = _skills[b];
        euint32 interestA = _interest[a];
        euint32 interestB = _interest[b];

        // intersection = skillsA & skillsB
        euint32 intersection = FHE.and(skillsA, skillsB);

        // check intersection != 0  --> we need an ebool: (intersection != 0)
        ebool intersectionIsZero = FHE.eq(intersection, FHE.asEuint32(0));
        // hasCommon = NOT(intersectionIsZero)
        ebool hasCommon = FHE.not(intersectionIsZero);

        // sameInterest = eq(interestA, interestB)
        ebool sameInterest = FHE.eq(interestA, interestB);

        // final match = hasCommon AND sameInterest
        ebool matchResult = FHE.and(hasCommon, sameInterest);

        // store result under canonical pair key
        bytes32 k = _pairKey(a, b);
        _matches[k] = matchResult;
        _matchExists[k] = true;

        // grant access: allow contract and both participants to access the match result
        FHE.allowThis(matchResult);
        FHE.allow(matchResult, a);
        FHE.allow(matchResult, b);
        FHE.allow(matchResult, owner);

        emit MatchComputed(a, b);
    }

    /// @notice Compute matches for single participant against a range of participants (useful to batch)
    /// @param forParticipant address to compute matches for
    /// @param start inclusive index in participants array
    /// @param end exclusive index in participants array
    /// @dev This design avoids single huge gas call; caller picks ranges.
    function computeMatchesForRange(address forParticipant, uint256 start, uint256 end) external {
        require(_registered[forParticipant], "participant not registered");
        require(start <= end && end <= _participants.length, "invalid range");

        for (uint256 i = start; i < end; i++) {
            address other = _participants[i];
            if (other == forParticipant) { continue; }
            // compute match (safe to call computeMatch repeatedly; it overwrites stored value)
            computeMatch(forParticipant, other);
        }
    }

    /// @notice Get encrypted match handle for pair (a,b) as bytes32 (for decryption requests offchain)
    /// @param a address
    /// @param b address
    /// @return bytes32 handle representing the encrypted boolean
    function getMatchHandle(address a, address b) external view returns (bytes32) {
        require(_registered[a] && _registered[b], "not registered");
        bytes32 k = _pairKey(a, b);
        require(_matchExists[k], "match not computed");
        return FHE.toBytes32(_matches[k]);
    }

    /// @notice Owner can publish (make publicly decryptable) a stored match for a pair
    /// @dev Owner should be careful — public decryption reveals result to everyone.
    function publishMatch(address a, address b) external onlyOwner {
        bytes32 k = _pairKey(a, b);
        require(_matchExists[k], "match not computed");
        ebool matchResult = _matches[k];
        FHE.makePubliclyDecryptable(matchResult);
        emit MatchPublished(a, b);
    }

    /// @notice Owner can grant decrypt access to a stored match to a specific address
    function grantMatchAccess(address a, address b, address to) external onlyOwner {
        require(to != address(0), "invalid address");
        bytes32 k = _pairKey(a, b);
        require(_matchExists[k], "match not computed");
        FHE.allow(_matches[k], to);
    }

    /// @notice For debugging/owner-only: get the raw handle of a participant's skills or interest (as bytes32)
    /// @dev Owner-only to avoid leaking handles casually.
    function getParticipantSkillsHandle(address participant) external view onlyOwner returns (bytes32) {
        require(_registered[participant], "not registered");
        return FHE.toBytes32(_skills[participant]);
    }

    function getParticipantInterestHandle(address participant) external view onlyOwner returns (bytes32) {
        require(_registered[participant], "not registered");
        return FHE.toBytes32(_interest[participant]);
    }
}
