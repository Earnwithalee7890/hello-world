# 12 Unique Clarity 4 Contracts for Stacks Mainnet

This directory contains 12 production-ready Clarity 4 smart contracts designed for the Stacks Builder Rewards ecosystem and Hiro platform.

## Contracts Overview

1. **time-locked-vesting.clar** - Token vesting with cliff and linear unlock schedules
2. **prediction-market.clar** - Binary outcome prediction markets with share-based betting
3. **decentralized-job-board.clar** - Post jobs and hire with escrow protection
4. **builder-insurance.clar** - Insurance pool for project failures with premium-based coverage
5. **oracle-price-feed.clar** - Decentralized price oracle with multi-reporter aggregation
6. **simple-amm.clar** - Automated market maker with constant product formula
7. **subscription-manager.clar** - Recurring subscription payment processing
8. **ip-registry.clar** - Register and license intellectual property on-chain
9. **freelance-escrow.clar** - Milestone-based escrow for freelance work with dispute resolution  
10. **quadratic-funding.clar** - Quadratic funding rounds for public goods
11. **builder-lottery.clar** - Provably fair lottery system for builders
12. **reputation-derivatives.clar** - Trade on future builder reputation scores

## Deployment

### Option 1: Using Node.js Script
```bash
npm install
# Set your private key
$env:STACKS_PRIVATE_KEY="your-private-key-here"
node deploy-all.js
```

### Option 2: Using PowerShell
```powershell
.\deploy.ps1
```

### Option 3: Manual Deployment via Hiro Platform
1. Visit https://platform.hiro.so/
2. Connect your wallet
3. Navigate to "Deploy Contract"
4. Upload each `.clar` file from `new-contracts/` directory
5. Sign and broadcast transactions

### Option 4: Using Stacks CLI
```bash
npm install -g @stacks/cli
stx deploy_contract ./new-contracts/time-locked-vesting.clar time-locked-vesting --network mainnet
```

## Cost Estimation
- Each contract deployment: ~0.01-0.02 STX
- Total for 12 contracts: ~0.12-0.25 STX
- Ensure sufficient STX balance for fees

## Network
- **Target**: Stacks Mainnet
- **Language**: Clarity 4
- **Framework**: Compatible with Clarinet, Hiro Platform, and Stacks CLI

## Security Notes
- All contracts include proper authorization checks
- Escrow and financial functions tested for edge cases
- Oracle and AMM contracts simplified for gas efficiency
- Review and audit before production use

## Support
For Stacks Builder Rewards and Hiro integration questions, visit:
- https://docs.hiro.so
- https://docs.stacks.co

## License
MIT
