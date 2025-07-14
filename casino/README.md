 # Ethereum Casino Dapp

A full-stack decentralized application (Dapp) for a simple on-chain casino game, built with Solidity (smart contract), Truffle (deployment), and React (frontend). Players can bet Ether on numbers, and winners are rewarded automatically on-chain.

## Features
- **Smart Contract Casino**: Players bet on numbers (1-10); winners split the pot.
- **Fully On-Chain**: All bets and payouts are handled by the Ethereum smart contract.
- **React Frontend**: User-friendly interface for betting and ending rounds.
- **MetaMask Integration**: Connect and play using your Ethereum wallet.

## Prerequisites
- [Node.js & npm](https://nodejs.org/)
- [Truffle](https://trufflesuite.com/truffle/): `npm install -g truffle`
- [Ganache](https://trufflesuite.com/ganache/) (for local blockchain)
- [MetaMask](https://metamask.io/) browser extension

## Project Structure
```
casino/
  contracts/         # Solidity smart contracts
    Casino.sol
  migrations/        # Truffle deployment scripts
  client/            # React frontend
    src/
      App.js         # Main React app
      Casino.json    # ABI for contract
  truffle-config.js  # Truffle configuration
```

## Smart Contract: `Casino.sol`
- Players bet Ether on a number between 1 and 10.
- Each round, multiple bets are accepted until the round is ended.
- When the round ends, a (pseudo-)random number is generated.
- All players who bet on the winning number split the total pot.
- Contract owner can kill the contract.

## Local Blockchain Setup
1. **Start Ganache** (GUI or CLI):
   - GUI: Open Ganache and start a workspace (default: `localhost:7545`).
   - CLI: `ganache-cli --port 7545`

2. **Configure Truffle** (already set in `truffle-config.js`):
   ```js
   networks: {
     development: {
       host: "127.0.0.1",
       port: 7545,
       network_id: "5777"
     }
   }
   ```

## Deploying the Smart Contract
1. Open a terminal in the `casino/` directory.
2. Install dependencies (if needed):
   ```bash
   npm install
   ```
3. Compile and deploy the contract:
   ```bash
   truffle migrate --network development
   ```
   This deploys `Casino.sol` to your local blockchain with a minimum bet of 0.1 Ether.

## Frontend Setup (React)
1. Open a new terminal in `casino/client/`.
2. Install dependencies:
   ```bash
   npm install
   ```
3. Start the React app:
   ```bash
   npm start
   ```
   The app will open at [http://localhost:3000](http://localhost:3000).

## Connecting the Frontend to the Contract
- By default, the frontend expects the contract to be deployed at a specific address (see `CONTRACT_ADDRESS` in `App.js`).
- After deploying, update the contract address in `client/src/App.js` if needed:
  ```js
  const CONTRACT_ADDRESS = "<your deployed contract address>";
  ```
- Copy the latest ABI from `build/contracts/Casino.json` to `client/src/Casino.json` if you redeploy or modify the contract.

## Usage Guide
1. **Connect MetaMask**: Ensure MetaMask is set to the local network (localhost:7545) and has accounts with Ether (Ganache provides these).
2. **Place a Bet**:
   - Enter an amount (≥ minimum bet) and select a number (1-10).
   - Click "Place Bet".
3. **End the Round**:
   - Click "End Round" to generate a winner and distribute prizes.
   - Winners receive Ether directly to their wallet.

## Troubleshooting
- **MetaMask not connecting**: Ensure MetaMask is on the correct network (localhost:7545) and has unlocked accounts.
- **Contract address mismatch**: Update `CONTRACT_ADDRESS` in the frontend to match the deployed address.
- **ABI mismatch**: Copy the latest ABI to the frontend if you change the contract.
- **Port conflicts**: Make sure Ganache and React are running on their default ports (7545 and 3000).

## License
MIT
