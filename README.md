
## Overview

This smart contract system facilitates decentralized energy trading between households with solar panels. Producers can sell their surplus energy directly to consumers within their neighborhood, with automatic settlement and transparent pricing mechanisms.

## Key Features

### Energy Producer Management
- Register as energy producer with solar capacity details
- List excess energy available for sale with pricing
- Track total energy produced and sold
- Manage energy inventory in real-time

### Energy Consumer Operations
- Purchase energy directly from producers
- View available energy listings in the neighborhood
- Track energy consumption and purchase history
- Transparent pricing and availability

### Automated Settlement System
- STX-based payments for energy transactions
- Instant settlement upon purchase confirmation
- Transaction history and audit trails
- Secure escrow during energy transfers

### Grid Statistics & Monitoring
- Total energy traded on the platform
- Active producer and consumer counts
- Price discovery and market dynamics
- Energy availability tracking

## Technical Architecture

### Data Structures

**Producer Registry**
- Solar capacity (kWh)
- Available energy for sale
- Price per kWh in micro-STX
- Total energy produced and sold
- Registration timestamp

**Energy Listings**
- Available energy amount
- Price per unit
- Producer address
- Listing status

**Transaction Records**
- Buyer and seller addresses
- Energy amount traded
- Settlement price
- Transaction timestamp

## Core Functions

### Producer Functions
- `register-producer`: Register as energy producer with solar capacity
- `list-energy`: List available excess energy for sale
- `update-energy-price`: Adjust pricing for listed energy
- `withdraw-listing`: Remove energy listing from marketplace

### Consumer Functions
- `purchase-energy`: Buy energy from available listings
- `get-available-energy`: Query all available energy listings
- `get-purchase-history`: View personal transaction history

### Administrative Functions
- `get-grid-statistics`: Retrieve platform-wide metrics
- `get-producer-info`: Query producer details
- `verify-transaction`: Validate completed transactions

## Usage

### For Energy Producers

1. Register as a producer with your solar panel capacity
2. List your excess energy with desired pricing
3. Receive STX payments automatically when energy is purchased
4. Update pricing based on supply and demand

### For Energy Consumers

1. Browse available energy listings in your neighborhood
2. Purchase energy at competitive rates
3. Complete instant settlement in STX
4. Track your energy consumption

## Security Features

- Producer verification and registration
- Secure payment escrow
- Energy availability validation
- Double-spend protection
- Transaction immutability

## Smart Contract Details

- **Language**: Clarity
- **Platform**: Stacks blockchain
- **Token**: STX for settlements
- **Precision**: Micro-STX units

## Development

Built with Clarinet CLI for local development and testing.

### Prerequisites
- Clarinet CLI installed
- Node.js for testing

### Commands
```bash
clarinet check          # Validate contract syntax
clarinet test           # Run test suite
clarinet console        # Interactive testing
```

## Economic Model

The platform operates on a free-market model where:
- Producers set their own energy prices
- Consumers choose based on price and availability
- Market dynamics determine fair pricing
- No platform fees (gas costs only)

## Future Enhancements

- Time-based pricing (peak/off-peak)
- Energy credit systems
- Carbon offset tracking
- Multi-neighborhood trading
- Renewable energy certificates

## License

MIT License
