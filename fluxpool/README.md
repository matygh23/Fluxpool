# Fluxpool

A decentralized asset registry and liquidity pool protocol built on Stacks blockchain using Clarity smart contracts.

## Overview

Fluxpool enables users to create liquidity pools with STX (alpha assets) and custom tokens (beta assets), providing seamless asset conversion with automated market maker functionality. The protocol maintains a registry of asset ownership and facilitates efficient trading between paired assets.

## Key Features

- **Asset Registry**: Centralized registration system for tracking asset balances and ownership
- **Liquidity Provision**: Users can provide liquidity to earn ownership tokens representing their pool share
- **Asset Conversion**: Swap between STX and registered tokens with a 0.3% protocol fee
- **Ownership Tracking**: Transparent ownership token system for liquidity providers
- **Transaction Catalog**: Complete history of all registry operations and conversions

## Core Functionality

### Pool Creation
- Initialize new liquidity pools with STX and custom tokens
- Receive ownership tokens proportional to your contribution
- Set the foundation for decentralized trading

### Liquidity Management
- **Add Liquidity**: Deposit STX and tokens to receive ownership tokens
- **Remove Liquidity**: Burn ownership tokens to withdraw your proportional share
- **Balanced Deposits**: System ensures proper asset ratios are maintained

### Asset Conversion
- **STX → Token**: Convert STX to registered tokens
- **Token → STX**: Convert registered tokens back to STX
- **0.3% Fee**: Protocol fee applied to all conversions
- **Slippage Protection**: Minimum output amounts to protect against unfavorable trades

## Technical Architecture

### Registry System
The protocol maintains several key data structures:
- Asset balances for both STX and tokens
- Ownership token distribution among liquidity providers
- Transaction history with complete audit trail
- Registry status and configuration

### Conversion Engine
Uses automated market maker (AMM) formulas to calculate:
- Asset conversion rates with protocol fees
- Required input amounts for desired outputs
- Ownership token proportions for liquidity operations

### Security Features
- Permission-based operations with proper validation
- Slippage protection for all conversions
- Asset type verification for registered tokens
- Comprehensive error handling and status checks

## Usage Examples

### Creating a New Pool
```clarity
(create-registry .my-token u1000000 u1000000) ;; Create pool with 1M STX and 1M tokens
```

### Adding Liquidity
```clarity
(register-assets .my-token u500000 u500000 u450000) ;; Add 500K each, expect min 450K ownership tokens
```

### Converting Assets
```clarity
(convert-alpha-to-beta .my-token u100000 u95000) ;; Convert 100K STX, expect min 95K tokens
(convert-beta-to-alpha .my-token u100000 u95000) ;; Convert 100K tokens, expect min 95K STX
```

### Removing Liquidity
```clarity
(deregister-assets .my-token u50000 u45000 u45000) ;; Burn 50K ownership tokens
```

## Query Functions

- `inspect-registry-assets`: View current pool balances
- `inspect-ownership-tokens`: Check user's ownership token balance
- `inspect-total-ownership-tokens`: View total ownership tokens in circulation
- `inspect-registry-status`: Check if registry is active
- `calculate-asset-conversion`: Preview conversion amounts
- `calculate-required-quantity`: Calculate required input for desired output

## Error Codes

- `u900`: Permission denied
- `u901`: Asset unavailable
- `u902`: Invalid quantity
- `u903`: Unfavorable conversion (slippage protection)
- `u904`: Asset type error
- `u905`: Registry failure
- `u906`: Registry already active
- `u907`: Registry inactive

## Token Standards

Fluxpool works with any token implementing the `registrable-asset` trait, which includes:
- Standard transfer functionality
- Metadata queries (name, symbol, decimals)
- Balance and supply information
- Token URI support

## Security Considerations

- Always use slippage protection parameters
- Verify token contracts before creating pools
- Monitor ownership token balances
- Review transaction history for transparency
- Consider impermanent loss when providing liquidity

## Development Status

This is Version 8 of the Asset Registry Protocol, featuring a mature registry and catalog-focused architecture with comprehensive functionality for decentralized asset management and trading.
