# BitDEX: Non-Custodial Bitcoin DEX on Hemi

BitDEX is a trustless, non-custodial decentralized exchange built on the Hemi Network. It enables users to securely swap native Bitcoin for EVM assets (like USDC) without ever relinquishing control of their private keys to a bridge or centralized custodian.

## Why Hemi?

Traditional cross-chain swaps rely on complex multi-sig bridges or centralized entities, which are frequent targets for exploits. BitDEX leverages **Hemi's hVM (Hemi Virtual Machine)** and its native **Bitcoin Precompiles**.

- **Dual-Chain Awareness**: Hemi's hVM incorporates a full Bitcoin node, allowing smart contracts to "see" and verify Bitcoin transactions directly from the EVM.
- **Trustless Verification**: Instead of relying on an oracle, our contract queries the `IBitcoinKit` precompile to mathematically prove a Bitcoin payment occurred.
- **Bitcoin Security**: Settling on Hemi means inheriting the security of both Ethereum and Bitcoin via Hemi's Proof-of-Proof (PoP) consensus.

## Core Architecture

The BitDEX flow is split into three main phases:

1.  **Intent Creation (Hemi)**: A "Maker" locks USDC into the BitDEX smart contract and specifies a required Bitcoin amount and their destination BTC address.
2.  **Bitcoin Fulfillment (Bitcoin)**: A "Taker" sends the required native Bitcoin to the Maker's address. To prevent front-running, the Taker includes an `OP_RETURN` output containing their own Hemi address.
3.  **Settlement (Hemi)**: Once the BTC transaction has sufficient confirmations, the Taker submits the Bitcoin `TxID` to the Hemi contract. The contract verifies the transaction via hBK precompiles and automatically releases the USDC to the Taker.

## Tech Stack

- **Smart Contracts**: Solidity ^0.8.20, Hemi Bitcoin Kit (hBK).
- **Frontend**: Next.js 15 (App Router), TypeScript.
- **Web3 Integration**: Wagmi, Viem (EVM) and Sats-Connect (Bitcoin).
- **Pricing**: Real-time BTC/USDT price feeds via Binance API.

## Project Structure

- `bitdex-contracts/`: Contains the Solidity source code, deployment scripts, and Hardhat configuration.
- `bitdex-frontend/`: The Next.js web application for interacting with the protocol.

## Safety Notice

**BETA SOFTWARE**: This project is currently under development. While the logic is functional on Hemi Mainnet, users should only use **small amounts** for testing purposes.

---

Built with 🧡 on the Hemi Network.
