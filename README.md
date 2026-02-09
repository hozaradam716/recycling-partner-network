A blockchain-based platform for registering, verifying, and rewarding recycling partners and collection agents who contribute to environmental sustainability.

## Overview

The Recycling Partner Network is a decentralized system that manages a verified network of recyclers and collection agents. Partners earn rewards based on their contribution levels, verification status, and successful recycling activities. The platform tracks material collection, weight processed, and distributes incentives transparently.

## Core Features

### Partner Registration & Verification
- Register as a recycler or collection agent
- Multi-level verification system (unverified, basic, advanced, premium)
- Profile management with contact information and location data
- Status tracking (active, suspended, banned)

### Material Collection Tracking
- Log collection activities with material type and weight
- Track total materials processed per partner
- Maintain detailed collection history
- Support multiple material categories (plastic, glass, metal, paper, organic, electronic)

### Reward Distribution
- Automated reward calculation based on collection volume
- Verification tier multipliers for enhanced rewards
- Performance-based bonus system
- Transparent reward history tracking

### Network Management
- Administrative controls for partner verification
- Partner suspension and ban capabilities
- Platform-wide statistics and metrics
- Material type management and tracking

## Technical Architecture

### Data Structures

**Partner Profile**
- Unique partner ID
- Partner type (recycler/collection-agent)
- Verification level
- Status flag
- Contact information
- Geographic location
- Registration block height
- Total materials collected
- Total rewards earned
- Collection count

**Collection Record**
- Collection ID
- Partner ID
- Material type
- Weight in kilograms
- Timestamp
- Reward amount
- Verification status

**Statistics**
- Total registered partners
- Total materials collected
- Total rewards distributed
- Active partner count

### Key Operations

1. **Partner Management**
   - Register new partners
   - Update partner profiles
   - Verify partner credentials
   - Change partner status

2. **Collection Processing**
   - Record new collections
   - Calculate rewards automatically
   - Update partner statistics
   - Verify collection authenticity

3. **Rewards System**
   - Base reward rate per kilogram
   - Verification tier multipliers
   - Performance bonus calculations
   - Accumulated reward tracking

4. **Administrative Functions**
   - Upgrade verification levels
   - Suspend/reactivate partners
   - Ban problematic partners
   - Update platform parameters

## Reward Calculation

Rewards are calculated using the formula:
```
Base Reward = Weight (kg) × Base Rate
Tier Multiplier = 1.0 (unverified) to 2.0 (premium)
Final Reward = Base Reward × Tier Multiplier
```

### Verification Tiers
- **Unverified**: 1.0x multiplier
- **Basic**: 1.2x multiplier
- **Advanced**: 1.5x multiplier
- **Premium**: 2.0x multiplier

## Usage Examples

### Register as a Recycler
```clarity
(contract-call? .recycling-partner-network register-partner 
  "recycler" 
  "Green Recycling Co" 
  "contact@greenrecycling.com" 
  "123 Eco Street, Green City")
```

### Log a Collection
```clarity
(contract-call? .recycling-partner-network record-collection 
  u1 
  "plastic" 
  u150)
```

### Upgrade Verification
```clarity
(contract-call? .recycling-partner-network upgrade-partner-verification 
  u1 
  "advanced")
```

## Material Types Supported

- Plastic (bottles, containers, packaging)
- Glass (bottles, jars, containers)
- Metal (aluminum, steel, copper)
- Paper (cardboard, newspaper, office paper)
- Organic (compostable materials)
- Electronic (e-waste, batteries, circuits)

## Security Features

- Owner-only administrative functions
- Partner status validation
- Collection verification requirements
- Input validation for all operations
- Protected reward distribution

## Development Setup

### Prerequisites
- Clarinet CLI installed
- Clarity language support

### Installation
```bash
git clone <repository-url>
cd recycling-partner-network
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Smart Contract Functions

### Public Functions
- `register-partner` - Register as a recycling partner
- `record-collection` - Log material collection activity
- `update-partner-info` - Update partner contact details
- `claim-rewards` - Withdraw accumulated rewards

### Administrative Functions
- `upgrade-partner-verification` - Increase verification tier
- `suspend-partner` - Temporarily suspend a partner
- `reactivate-partner` - Restore suspended partner
- `ban-partner` - Permanently ban a partner

### Read-Only Functions
- `get-partner-details` - Retrieve partner information
- `get-collection-record` - Fetch specific collection data
- `get-partner-collections` - List all partner collections
- `get-platform-stats` - View network-wide statistics
- `calculate-reward` - Preview reward for collection amount

## Future Enhancements

- Multi-signature verification for large collections
- Geographic zone management
- Seasonal reward adjustments
- Partner reputation scoring
- Collection goal tracking
- Automated compliance reporting

## License

MIT License

## Contributing

Contributions welcome. Please submit pull requests with detailed descriptions of changes.

## Contact

For questions or support, please open an issue in the repository.
