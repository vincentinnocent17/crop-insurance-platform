
A decentralized crop insurance system built on Stacks blockchain that provides automated payouts based on verified weather conditions. Farmers can purchase coverage against adverse weather events, and claims are automatically processed through oracle-supplied weather data.

## Overview

This platform revolutionizes agricultural risk management by eliminating traditional insurance bureaucracy. Farmers purchase policies that specify coverage parameters, and when weather conditions breach predefined thresholds, payouts execute automatically without manual claim processing.

## Core Features

### Policy Management
- Farmers create customized insurance policies with specific coverage amounts
- Policies define weather thresholds (rainfall, temperature extremes, drought periods)
- Coverage periods are time-bound with clear start and end dates
- Premium calculations based on coverage amount and risk factors

### Weather Oracle Integration
- Authorized oracle accounts submit verified weather data
- Multiple data points tracked: precipitation levels, temperature ranges, humidity
- Historical weather records maintained on-chain for transparency
- Oracle validation ensures data integrity

### Automated Claims Processing
- System continuously monitors weather conditions against policy parameters
- When thresholds are breached, claims activate automatically
- Payouts calculated based on severity and coverage terms
- No manual intervention required for claim approval

### Pool-Based Funding
- Insurance pool funded by premium collections
- Pool balance tracked in real-time
- Liquidity providers can contribute to expand coverage capacity
- Transparent accounting of inflows and outflows

## Technical Architecture

### Contract Components

**Data Structures**
- Policy records containing farmer details, coverage parameters, and status
- Weather data entries with timestamps and measurement values
- Claim records tracking payout history
- Oracle registry for authorized data providers

**Core Functions**
- Policy creation and premium payment
- Weather data submission by oracles
- Automated claim evaluation and processing
- Pool management and balance tracking
- Administrative controls for oracle management

**Safety Features**
- Policy expiration checks prevent outdated claims
- Balance validations ensure pool solvency
- Oracle authorization prevents data manipulation
- Immutable claim records for audit trails

## Usage Workflow

1. **Policy Purchase**: Farmer specifies coverage amount, weather thresholds, and coverage period
2. **Premium Payment**: Required premium transferred to insurance pool
3. **Weather Monitoring**: Authorized oracles submit periodic weather measurements
4. **Automatic Evaluation**: System checks weather data against policy thresholds
5. **Claim Execution**: When conditions trigger coverage, payout processes automatically
6. **Fund Distribution**: Covered amount transferred directly to farmer's wallet

## Contract Constants

- Minimum coverage period: 30 days
- Maximum coverage period: 365 days
- Oracle authorization required for data submission
- Policy status tracking (active, claimed, expired)

## Error Handling

The contract includes comprehensive error codes for:
- Unauthorized access attempts
- Insufficient pool balance scenarios
- Invalid policy parameters
- Duplicate claim prevention
- Expired policy detection

## Security Considerations

- Only contract owner can authorize oracles
- Policies immutable once created
- Claims processed only once per policy
- Weather data timestamped and permanent
- Pool balance protected by validation checks

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run contract tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

## Future Enhancements

- Multi-oracle consensus mechanisms
- Dynamic premium pricing based on historical data
- Partial payout calculations for varying severity levels
- Policy renewal options
- Reinsurance pool integration

## License

MIT License - Agricultural innovation for financial inclusion
