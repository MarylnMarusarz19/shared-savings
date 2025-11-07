# Shared Savings

A smart contract suite for savings with a focus on user privacy, verifiability, and low-friction UX.

## Overview

Shared Savings is a decentralized savings platform built on the Stacks blockchain using Clarity smart contracts. The system enables users to create and manage savings accounts with enhanced privacy features while maintaining full transparency and verifiability on-chain.

## Features

- **Privacy-Focused**: User savings data is managed with privacy considerations at the forefront
- **Verifiable**: All transactions and savings operations are fully auditable on-chain
- **Low-Friction UX**: Simple and intuitive interfaces for depositing, withdrawing, and managing savings
- **Secure**: Built with Clarity's security guarantees and decidability features

## Architecture

The Shared Savings system consists of modular smart contracts:

### Savings Router

The `savings-router` contract serves as the main orchestration layer for all savings interactions. It handles:
- Deposit routing and processing
- Withdrawal management
- Account balance tracking
- Interest calculation and distribution
- Access control and permissions

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for interacting with deployed contracts

### Installation

1. Clone the repository:
```bash
git clone https://github.com/MarylnMarusarz19/shared-savings.git
cd shared-savings
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

### Development

Run tests:
```bash
npm test
```

Start local development environment:
```bash
clarinet integrate
```

## Contract Structure

```
contracts/
├── savings-router.clar    # Main routing and orchestration contract
```

## Usage

### Depositing Funds

Users can deposit STX tokens into their savings account through the router contract:

```clarity
(contract-call? .savings-router deposit u1000000)
```

### Withdrawing Funds

Withdraw accumulated savings:

```clarity
(contract-call? .savings-router withdraw u500000)
```

### Checking Balance

Query your current savings balance:

```clarity
(contract-call? .savings-router get-balance tx-sender)
```

## Security Considerations

- All functions include proper authentication checks
- Withdrawal amounts are validated against available balances
- No cross-contract calls or trait dependencies for simplified security auditing
- Integer overflow protection through Clarity's built-in safety features

## Testing

The project includes comprehensive test coverage:

```bash
clarinet test
```

## Deployment

Deploy to Stacks testnet:

```bash
clarinet deployments apply -p testnet
```

Deploy to Stacks mainnet:

```bash
clarinet deployments apply -p mainnet
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - see LICENSE file for details

## Contact

For questions and support, please open an issue in the GitHub repository.

## Roadmap

- [ ] Multi-signature savings accounts
- [ ] Automated savings goals and targets
- [ ] Interest-bearing savings pools
- [ ] Mobile wallet integration
- [ ] Advanced privacy features using zero-knowledge proofs
