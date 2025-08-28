// Basic Layout of a Contract:
// version
// imports
// errors
// interfaces, libraries, contracts
// Type declarations
// State variables
// Events
// Modifiers
// Functions

// Layout of Functions:
// constructor
// receive function (if exists)
// fallback function (if exists)
// external
// public
// internal
// private
// view & pure functions

// SPDX-License-Identifier: MIT

pragma solidity 0.8.19;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

/**
 * @title A sample Raffle Contract
 * @author BrunoDS
 * @notice This contract is for creating a sample raffle contract
 * @dev This implements the Chainlink VRF Version 2
 */
contract Raffle is VRFConsumerBaseV2Plus {
    /* Errors */
    error Raffle__UpkeepNotNeeded(
        uint256 currentBalance,
        uint256 numPlayers,
        uint256 raffleState
    );
    error Raffle__SendMoreToEnterRaffle();
    // error Raffle__NotEnoughEthSent();
    error Raffle__TransferFailed();
    error Raffle__RaffleNotOpen();

    /* Type declarations */
    enum RaffleState {
        OPEN,
        CALCULATING
    }

    /* State variables */
    // Chainlink VRF Variables
    uint256 private immutable I_SUBSCRIPTION_ID;
    bytes32 private immutable I_GAS_LANE;
    uint32 private immutable I_CALLBACK_GAS_LIMIT;
    uint16 private constant REQUEST_CONFIRMATIONS = 3;
    uint32 private constant NUM_WORDS = 1;

    /* Lottery Variables */
    uint256 private immutable I_ENTRANCE_FEE; // i_entranceFee; note[screaming-snake-case-immutable]: immutables should use SCREAMING_SNAKE_CASE
    address payable[] private s_players;
    uint256 private immutable I_INTERVAL; // @dev The duration of the lottery in seconds
    uint256 private s_lastTimeStamp; // @dev The last time the lottery was run
    address private s_recentWinner;
    RaffleState private s_raffleState; // @dev The state of the raffle, either OPEN or CALCULATING

    /* Events */
    event RequestedRaffleWinner(uint256 indexed requestId); // @dev Emitted when a random number is requested
    event RaffleEnter(address indexed player); // @dev Emitted when a player enters the raffle
    event WinnerPicked(address indexed player); // @dev Emitted when a winner is picked

    /* Functions */
    constructor(
        uint256 entranceFee,
        uint256 interval,
        address vrfCoordinatorV2,
        bytes32 gasLane, // keyHash
        uint256 subscriptionId,
        uint32 callbackGasLimit
    ) VRFConsumerBaseV2Plus(vrfCoordinatorV2) {
        I_ENTRANCE_FEE = entranceFee;
        I_INTERVAL = interval;
        I_GAS_LANE = gasLane;
        I_SUBSCRIPTION_ID = subscriptionId;
        I_CALLBACK_GAS_LIMIT = callbackGasLimit;
        s_lastTimeStamp = block.timestamp;
        s_raffleState = RaffleState.OPEN; // Initial state of the raffle
    }

    function enterRaffle() public payable {
        // require(msg.value >= i_entranceFee, "Not enough value sent"); // Less gas efficient
        // require(msg.value >= i_entranceFee, Raffle__SendMoreToEnterRaffle()); //ONLY TO USE ON SPECIFIC VERSIONS OF SOLIDITY *From 0.8.26

        if (msg.value < I_ENTRANCE_FEE) {
            revert Raffle__SendMoreToEnterRaffle();
        }
        if (s_raffleState != RaffleState.OPEN) {
            revert Raffle__RaffleNotOpen();
        }
        s_players.push(payable(msg.sender));
        emit RaffleEnter(msg.sender);
    }

    /**
     * @dev This is the function that the Chainlink Keeper nodes call
     * they look for `upkeepNeeded` to return True.
     * the following should be true for this to return true:
     * 1. The time interval has passed between raffle runs.
     * 2. The lottery is open.
     * 3. The contract has ETH.
     * 4. Implicity, your subscription is funded with LINK.
     */
    function checkUpkeep(
        bytes memory /* checkData */
    )
        public
        view
        returns (
            // override
            bool upkeepNeeded,
            bytes memory /* performData */
        )
    {
        bool isOpen = RaffleState.OPEN == s_raffleState;
        bool timePassed = ((block.timestamp - s_lastTimeStamp) > I_INTERVAL);
        bool hasPlayers = s_players.length > 0;
        bool hasBalance = address(this).balance > 0;
        upkeepNeeded = (timePassed && isOpen && hasBalance && hasPlayers);
        return (upkeepNeeded, "0x0"); // can we comment this out?
    }

    /**
     * @dev Once `checkUpkeep` is returning `true`, this function is called
     * and it kicks off a Chainlink VRF call to get a random winner.
     */
    function performUpkeep(
        bytes calldata /* performData */
    ) external /*override*/ {
        (bool upkeepNeeded, ) = checkUpkeep("");
        // require(upkeepNeeded, "Upkeep not needed");
        if (!upkeepNeeded) {
            revert Raffle__UpkeepNotNeeded(
                address(this).balance,
                s_players.length,
                uint256(s_raffleState)
            );
        }

        // Check to see if enough time has passed
        // if ((block.timestamp - s_lastTimeStamp) > I_INTERVAL) {
        //     revert();
        // }

        // Get our random number 2.5
        // 1. Request RNG.
        // 2. GET the random number from RNG.

        s_raffleState = RaffleState.CALCULATING; // Set the raffle state to CALCULATING to prevent new entries

        // Will revert if subscription is not set and funded.
        uint256 requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: I_GAS_LANE,
                subId: I_SUBSCRIPTION_ID,
                requestConfirmations: REQUEST_CONFIRMATIONS,
                callbackGasLimit: I_CALLBACK_GAS_LIMIT,
                numWords: NUM_WORDS,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    // Set nativePayment to true to pay for VRF requests with Sepolia ETH instead of LINK
                    VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
                )
            })
        );
        // Quiz... is this redundant?
        emit RequestedRaffleWinner(requestId);
    }

    // CEI: checks, effects, interactions Pattern

    /**
     * @dev This is the function that Chainlink VRF node
     * calls to send the money to the random winner.
     */
    function fulfillRandomWords(
        uint256,
        /* requestId */
        uint256[] calldata randomWords
    ) internal override {
        // Checks

        // Effects
        uint256 indexOfWinner = randomWords[0] % s_players.length; // Get a random index from the players array
        address payable recentWinner = s_players[indexOfWinner]; // Get the winner address
        s_recentWinner = recentWinner; // Store the winner address
        s_players = new address payable[](0); // Reset the players array for the next raffle
        s_raffleState = RaffleState.OPEN; // Set the raffle state back to OPEN for new entries
        s_lastTimeStamp = block.timestamp;
        emit WinnerPicked(recentWinner);

        // Interactions (External contract interactions)
        (bool success, ) = recentWinner.call{value: address(this).balance}(""); // Send the balance of the contract to the winner
        // require(success, "Transfer failed");
        if (!success) {
            revert Raffle__TransferFailed();
        }
    }

    /**
     * Getter Functions
     */
    function getRaffleState() public view returns (RaffleState) {
        return s_raffleState;
    }

    function getNumWords() public pure returns (uint256) {
        return NUM_WORDS;
    }

    function getRequestConfirmations() public pure returns (uint256) {
        return REQUEST_CONFIRMATIONS;
    }

    function getRecentWinner() public view returns (address) {
        return s_recentWinner;
    }

    function getPlayer(uint256 index) public view returns (address) {
        return s_players[index];
    }

    function getLastTimeStamp() public view returns (uint256) {
        return s_lastTimeStamp;
    }

    function getInterval() public view returns (uint256) {
        return I_INTERVAL;
    }

    function getEntranceFee() public view returns (uint256) {
        return I_ENTRANCE_FEE;
    }

    function getNumberOfPlayers() public view returns (uint256) {
        return s_players.length;
    }
    
}
