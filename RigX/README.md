# RigX 🚀⛏️

A deep space mining smart contract built on the Stacks blockchain that allows miners to deploy STX mining rigs and earn stellar rewards with cosmic amplifier bonuses.

## Overview

RigX contract simulates a futuristic mining operation where participants can:
- Deploy mining rigs using STX tokens
- Earn passive rewards over time
- Unlock cosmic amplifiers for 2x mining boosts
- Manage mining operations through various lifecycle functions

## Key Features

### 🛠️ Mining Rig Deployment
- **Minimum Deployment**: 1 STX (1,000,000 microSTX)
- **Scalable Power**: Deploy multiple rigs or upgrade existing ones
- **Instant Activation**: Start earning rewards immediately upon deployment

### ⚡ Cosmic Amplifier System
- **Unlock Threshold**: 150 days of continuous mining
- **Boost Multiplier**: 2x mining yield when active
- **Automatic Activation**: No manual intervention required

### 💎 Reward System
- **Base Yield**: 5% annual return on deployed STX
- **Dynamic Calculation**: Rewards calculated based on mining duration
- **Harvest Flexibility**: Claim rewards at any time

### 🛡️ Safety Features
- **Station Lockdown**: Emergency pause functionality
- **Emergency Evacuation**: Quick rig withdrawal (forfeits pending rewards)
- **Chief Engineer Controls**: Administrative functions for contract management

## Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `MIN-RIG-DEPLOYMENT` | 1 STX | Minimum STX required to deploy a rig |
| `STELLAR-CYCLES-PER-DAY` | 144 blocks | Approximate blocks per day |
| `COSMIC-AMPLIFIER-THRESHOLD` | 21,600 blocks | ~150 days to unlock amplifiers |
| `COSMIC-AMPLIFIER-BOOST` | 200% | 2x multiplier when amplifiers are active |
| `BASE-MINING-YIELD` | 5% | Annual base mining yield |

## Functions

### Public Functions (Miners)

#### `deploy-mining-rig(power: uint)`
Deploy a new mining rig or upgrade an existing one.

**Parameters:**
- `power`: Amount of STX to deploy (in microSTX)

**Requirements:**
- Station not in lockdown
- Power ≥ 1 STX
- Sufficient STX balance

**Returns:** `(ok true)` on success

```clarity
;; Deploy a 10 STX mining rig
(contract-call? .stellar-mining deploy-mining-rig u10000000)
```

#### `harvest-stellar-rewards()`
Harvest accumulated mining rewards.

**Requirements:**
- Station not in lockdown
- Active mining operation
- Pending rewards > 0
- Sufficient contract reserves

**Returns:** `(ok pending-harvest-amount)` on success

```clarity
;; Harvest all pending rewards
(contract-call? .stellar-mining harvest-stellar-rewards)
```

#### `decommission-rig(power: uint)`
Partially or fully decommission a mining rig.

**Parameters:**
- `power`: Amount of power to decommission

**Requirements:**
- Station not in lockdown
- Active mining operation
- Sufficient rig power
- Automatically harvests pending rewards

**Returns:** `(ok decommissioned-amount)` on success

#### `emergency-rig-evacuation()`
Emergency evacuation of all mining equipment (forfeits pending rewards).

**Requirements:**
- Active mining operation

**Returns:** `(ok evacuated-amount)` on success

### Read-Only Functions

#### `get-mining-operation(miner: principal)`
Get mining operation details for a specific miner.

**Returns:**
```clarity
{
  rig-power: uint,
  deployment-cycle: uint,
  last-harvest-cycle: uint,
  total-harvested: uint
}
```

#### `get-cosmic-amplifier-status(miner: principal)`
Get cosmic amplifier status for a miner.

**Returns:**
```clarity
{
  amplifier-active: bool,
  amplifier-activation-cycle: uint,
  mining-days: uint
}
```

#### `calculate-pending-harvest(miner: principal)`
Calculate pending stellar rewards for a miner.

**Returns:** `(ok pending-amount)` or `(ok u0)`

#### `get-total-deployed-rigs()`
Get total power deployed across all mining rigs.

#### `get-stellar-reserves()`
Get current stellar reward reserves in the contract.

#### `is-station-locked()`
Check if the mining station is in lockdown mode.

### Chief Engineer Functions (Admin Only)

#### `refill-stellar-reserves(amount: uint)`
Add STX to the reward reserves pool.

#### `set-station-lockdown(locked: bool)`
Enable or disable station lockdown mode.

#### `emergency-engineering-withdrawal(amount: uint)`
Emergency withdrawal of contract funds (admin only).

## Mining Economics

### Base Yield Calculation
```
Base Yield = (Rig Power × 5% × Mining Duration) / 365 days
```

### Cosmic Amplifier Boost
- **Activation**: After 150 days of continuous mining
- **Effect**: 2x multiplier on all rewards
- **Duration**: Permanent once activated

### Example Scenarios

**Scenario 1: Basic Mining**
- Deploy: 100 STX
- Duration: 30 days
- Base Yield: ~0.41 STX
- No amplifier bonus

**Scenario 2: Long-term Mining with Amplifier**
- Deploy: 100 STX
- Duration: 365 days (full year)
- Base Yield: 5 STX
- Amplifier Active: 10 STX total (2x boost for ~7.5 months)

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| `u100` | `ERR-NOT-CHIEF-ENGINEER` | Only chief engineer can perform this action |
| `u101` | `ERR-INSUFFICIENT-RESOURCES` | Insufficient resources for operation |
| `u102` | `ERR-NO-MINING-RIG` | No mining rig deployed |
| `u103` | `ERR-ENERGY-DEPLETED` | Insufficient STX balance or contract reserves |
| `u104` | `ERR-SOLAR-STORM` | Reserved for future use |
| `u105` | `ERR-STATION-LOCKDOWN` | Station is in lockdown mode |

## Security Features

### Access Controls
- **Chief Engineer**: Has administrative privileges, set to contract deployer
- **Miners**: Can only interact with their own mining operations
- **Lockdown Mode**: Prevents all mining operations during emergencies

### Safety Mechanisms
- **Emergency Evacuation**: Allows miners to quickly withdraw their STX
- **Automatic Harvesting**: Decommissioning automatically harvests pending rewards
- **Reserve Checks**: Prevents reward payouts exceeding contract reserves

## Deployment Considerations

### Before Deployment
1. Ensure sufficient STX for initial reserve funding
2. Test all functions on testnet
3. Verify cosmic amplifier timing calculations
4. Set appropriate minimum deployment amounts

### After Deployment
1. Fund stellar reward reserves using `refill-stellar-reserves`
2. Monitor contract reserves regularly
3. Use lockdown feature for emergency maintenance
4. Track total deployed rigs and mining activity

## Usage Examples

### For Miners

```clarity
;; Deploy a 50 STX mining rig
(contract-call? .stellar-mining deploy-mining-rig u50000000)

;; Check your mining status
(contract-call? .stellar-mining get-mining-operation tx-sender)

;; Check cosmic amplifier status
(contract-call? .stellar-mining get-cosmic-amplifier-status tx-sender)

;; Calculate pending rewards
(contract-call? .stellar-mining calculate-pending-harvest tx-sender)

;; Harvest rewards
(contract-call? .stellar-mining harvest-stellar-rewards)

;; Decommission 25 STX worth of mining power
(contract-call? .stellar-mining decommission-rig u25000000)
```

### For Chief Engineer

```clarity
;; Add 1000 STX to reward reserves
(contract-call? .stellar-mining refill-stellar-reserves u1000000000)

;; Enable station lockdown
(contract-call? .stellar-mining set-station-lockdown true)

;; Check contract status
(contract-call? .stellar-mining get-stellar-reserves)
(contract-call? .stellar-mining get-total-deployed-rigs)
```

## Technical Notes

- Built for Stacks blockchain using Clarity smart contract language
- Uses block height for time calculations (144 blocks ≈ 1 day)
- Employs safe math operations to prevent overflow/underflow
- Implements proper access controls and error handling

## Future Enhancements

Potential features for future versions:
- Multiple mining rig types with different yields
- Dynamic yield rates based on total network participation
- NFT-based mining equipment with unique properties
- Governance token for community decision-making
- Advanced amplifier types with different activation requirements