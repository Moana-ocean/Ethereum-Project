// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract Casino {
    address public owner;
    uint256 public minimumBet;
    uint256 public totalBet;
    uint256 public numberOfBets;
    uint256 public maxAmountOfBets = 100;
    address[] public players;
    uint256 public lastWinningNumber;
    address[] public lastWinners;

    struct Bet {
        uint256 amountBet;
        uint256 numberSelected;
    }

    // Each player can have multiple bets per round
    mapping(address => Bet[]) public playerBets;
    mapping(address => uint256) public playerWinnings;

    event BetPlaced(address indexed player, uint256 amount, uint256 number);
    event WinnerGenerated(uint256 number);
    event PrizesDistributed(uint256 number, uint256 winners, uint256 amountPerWinner);

    constructor(uint256 _minimumBet) {
        owner = msg.sender;
        if (_minimumBet != 0) minimumBet = _minimumBet;
    }

    function kill() public {
        require(msg.sender == owner, "Only owner can kill");
        selfdestruct(payable(owner));
    }

    // To bet for a number between 1 and 10 both inclusive
    function bet(uint256 numberSelected) public payable {
        require(numberSelected >= 1 && numberSelected <= 10, "Number out of range");
        require(msg.value >= minimumBet, "Bet below minimum");

        // Add player to players array if it's their first bet this round
        if (playerBets[msg.sender].length == 0) {
            players.push(msg.sender);
        }

        playerBets[msg.sender].push(Bet(msg.value, numberSelected));
        numberOfBets++;
        totalBet += msg.value;

        emit BetPlaced(msg.sender, msg.value, numberSelected);

        // Do NOT call generateNumberWinner() here!
    }

    // Generates a number between 1 and 10 that will be the winner
    function generateNumberWinner() public {
        require(players.length > 0, "No players");
        uint256 numberGenerated = (block.number % 10) + 1; // Not secure, for demo only
        lastWinningNumber = numberGenerated;
        distributePrizes(numberGenerated);
        emit WinnerGenerated(numberGenerated);
    }

    // Sends the corresponding ether to each winner depending on the total bets
    function distributePrizes(uint256 numberWinner) private {
        delete lastWinners; // Clear previous winners
        address[] memory winners = new address[](players.length);
        uint256 count = 0;

        // Find all winners (if a player has multiple winning bets, they only win once)
        for (uint256 i = 0; i < players.length; i++) {
            address playerAddress = players[i];
            Bet[] storage bets = playerBets[playerAddress];
            bool isWinner = false;
            for (uint256 j = 0; j < bets.length; j++) {
                if (bets[j].numberSelected == numberWinner) {
                    isWinner = true;
                    break;
                }
            }
            if (isWinner) {
                winners[count] = playerAddress;
                lastWinners.push(playerAddress);
                count++;
            }
            // Clear bets for next round
            delete playerBets[playerAddress];
        }

        uint256 winnerEtherAmount = 0;
        if (count > 0) {
            winnerEtherAmount = totalBet / count;
            for (uint256 j = 0; j < count; j++) {
                payable(winners[j]).transfer(winnerEtherAmount);
                playerWinnings[winners[j]] += winnerEtherAmount; // Track winnings
            }
        } else {
            // Optionally, handle the case where there are no winners (e.g., keep the pot for next round)
        }

        emit PrizesDistributed(numberWinner, count, winnerEtherAmount);

        // Reset state
        players = new address[](0);
        totalBet = 0;
        numberOfBets = 0;
    }

    // Helper to get all current players
    function getPlayers() public view returns (address[] memory) {
        return players;
    }

    // Helper to get all bets for a player
    function getPlayerBets(address player) public view returns (Bet[] memory) {
        return playerBets[player];
    }
}
