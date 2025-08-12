# Decentralized Energy Trading and Grid Management System

A comprehensive blockchain-based platform for managing renewable energy trading, grid balancing, and energy efficiency incentives using Clarity smart contracts on the Stacks blockchain.

## System Overview

This system consists of five interconnected smart contracts that enable:

- **Renewable Energy Certificate (REC) Trading**: Buy and sell clean energy credits
- **Peer-to-Peer Energy Trading**: Direct energy trading between households
- **Grid Balancing & Demand Response**: Real-time supply and demand management
- **EV Charging Coordination**: Manage charging stations and payments
- **Energy Efficiency Incentives**: Rebates for energy-saving improvements

## Smart Contracts

### 1. Renewable Energy Certificate Trading (`rec-trading.clar`)
- Issue RECs for renewable energy production
- Trade certificates between parties
- Track certificate ownership and transfers
- Verify renewable energy sources

### 2. Peer-to-Peer Energy Trading (`p2p-energy.clar`)
- Register energy producers and consumers
- Create energy trading offers
- Execute energy trades with automatic payments
- Track energy production and consumption

### 3. Grid Balancing and Demand Response (`grid-balancing.clar`)
- Monitor grid supply and demand
- Implement demand response programs
- Manage grid stability incentives
- Coordinate load balancing

### 4. Electric Vehicle Charging Coordination (`ev-charging.clar`)
- Register charging stations and operators
- Manage charging sessions and payments
- Coordinate charging schedules
- Track energy consumption

### 5. Energy Efficiency Incentive (`efficiency-incentive.clar`)
- Register energy efficiency programs
- Process rebate applications
- Verify energy savings
- Distribute incentive payments

## Key Features

- **Decentralized Trading**: Direct peer-to-peer energy transactions
- **Automated Payments**: Smart contract-based payment processing
- **Grid Stability**: Real-time demand response and load balancing
- **Incentive Programs**: Automated rebates for efficiency improvements
- **Transparent Tracking**: Immutable record of all energy transactions

## Data Structures

### Energy Units
- All energy measurements in kilowatt-hours (kWh)
- Prices denominated in microSTX (µSTX)
- Timestamps for all transactions

### User Roles
- **Producers**: Generate renewable energy
- **Consumers**: Purchase and use energy
- **Grid Operators**: Manage grid stability
- **Station Operators**: Manage EV charging stations

## Getting Started

1. Deploy contracts to Stacks testnet/mainnet
2. Register as energy producer, consumer, or operator
3. Start trading energy or participating in programs
4. Monitor transactions and earnings through contract calls

## Testing

Run the test suite with:
\`\`\`bash
npm test
\`\`\`

Tests cover all contract functions, error conditions, and integration scenarios.

## Security Considerations

- All contracts include proper access controls
- Input validation on all public functions
- Protection against common smart contract vulnerabilities
- Immutable transaction records for audit trails
  
