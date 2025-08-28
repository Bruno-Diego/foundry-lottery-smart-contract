# Foundry Smart Contract Lottery

This project is a fully on-chain lottery (raffle) smart contract system built with [Foundry](https://book.getfoundry.sh/) and Solidity.  
It was developed as part of the **Foundry Fundamentals** course by Cyfrin Updraft.

## Overview

The lottery contract allows users to enter by paying an entrance fee. At regular intervals, a random winner is selected using Chainlink VRF (Verifiable Random Function), and the entire contract balance is sent to the winner. The system is designed to be automated and secure, leveraging Chainlink Automation and VRF for randomness.

## Features

- **Automated Raffle:** Uses Chainlink Automation to trigger winner selection at set intervals.
- **Provable Randomness:** Integrates Chainlink VRF v2.5 for secure, verifiable random winner selection.
- **Upgradeable Configuration:** Easily switch between local, testnet, and mainnet environments using the provided scripts and configuration files.
- **Comprehensive Testing:** Includes unit tests for all major contract functions using Foundry's testing framework.

## Structure

- `src/Raffle.sol`: Main lottery smart contract.
- `script/DeployRaffle.s.sol`: Script for deploying the contract and setting up Chainlink VRF subscriptions.
- `script/HelperConfig.s.sol`: Network configuration helper for different environments.
- `script/Interactions.s.sol`: Utility scripts for interacting with Chainlink VRF (create/fund subscription, add consumer).
- `test/unit/RaffleTest.t.sol`: Unit tests for the Raffle contract.

## How It Works

1. **Deployment:** Deploy the contract using the provided scripts. The scripts will automatically create and fund a Chainlink VRF subscription if needed.
2. **Entering the Raffle:** Users enter the raffle by sending ETH to the contract via the `enterRaffle` function.
3. **Winner Selection:** At set intervals, Chainlink Automation triggers the contract to request a random number from Chainlink VRF. The winner is selected and awarded the contract balance.
4. **Reset:** The contract resets for the next round.

## Getting Started

1. **Clone the repository**
2. **Install Foundry** ([instructions](https://book.getfoundry.sh/getting-started/installation))
3. **Install dependencies:**  
   ```shell
   forge install
   ```
4. **Run tests:**  
   ```shell
   forge test
   ```
5. **Deploy locally:**  
   ```shell
   forge script script/DeployRaffle.s.sol --fork-url <your_rpc_url> --broadcast
   ```

## Credits

Developed by BrunoDS as part of the **Foundry Fundamentals** course by [Cyfrin Updraft](https://updraft.cyfrin.io/).

---

**Note:** This project is for educational purposes and should not be used in production without further