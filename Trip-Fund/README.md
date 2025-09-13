# Save2Travel Smart Contract

## Overview

Save2Travel is a decentralized travel savings platform built on the Stacks blockchain that enables users to create savings goals, contribute funds, and earn rewards for achieving travel milestones. The platform gamifies the savings process through milestone rewards and community contributions.

## Features

### Core Functionality
- **Travel Goal Creation**: Create personalized travel savings goals with target amounts and deadlines
- **Flexible Contributions**: Contribute to your own or others' travel goals
- **Milestone Rewards**: Earn rewards when reaching 25%, 50%, 75%, and 100% of savings targets
- **Goal Management**: Cancel active goals or withdraw funds from completed/expired goals
- **Progress Tracking**: Monitor savings progress with detailed analytics

### Security Features
- Input validation and sanitization
- Overflow protection for mathematical operations
- Access control for goal management
- Safe fund transfer mechanisms
- Emergency withdrawal functionality (admin only)

## Contract Architecture

### Constants
- **Minimum Savings**: 1 STX (1,000,000 microSTX)
- **Maximum Goals per User**: 10 goals
- **Reward Percentage**: 5% for completed goals
- **Early Withdrawal Penalty**: 10%
- **Maximum Goal ID**: 1,000,000
- **Maximum Reward Amount**: 1,000 STX

### Data Structures

#### Travel Goals
```clarity
{
  creator: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  target-amount: uint,
  current-amount: uint,
  deadline: uint,
  status: uint, // 1=Active, 2=Completed, 3=Cancelled
  created-at: uint,
  completed-at: (optional uint),
  destination: (string-ascii 50),
  reward-claimed: bool
}
```

#### User Data
- Goal tracking with active goal lists
- Savings statistics (total saved, goals completed, rewards earned)
- Contribution history per goal

#### Milestones
- Boolean flags for 25%, 50%, 75%, and 100% completion
- Automated milestone detection and reward eligibility

## Public Functions

### Goal Management

#### `create-travel-goal`
Creates a new travel savings goal.

**Parameters:**
- `title` (string-ascii 100): Goal title
- `description` (string-ascii 500): Goal description
- `target-amount` (uint): Target savings amount in microSTX
- `deadline` (uint): Goal deadline
- `destination` (string-ascii 50): Travel destination

**Returns:** Goal ID (uint)

#### `contribute-to-goal`
Contributes STX to a specific travel goal.

**Parameters:**
- `goal-id` (uint): Target goal identifier
- `amount` (uint): Contribution amount in microSTX

**Returns:** New total amount (uint)

#### `withdraw-from-goal`
Withdraws contributed funds from a goal.

**Parameters:**
- `goal-id` (uint): Goal identifier

**Returns:** Withdrawal amount (uint)

#### `cancel-goal`
Cancels an active goal (creator only).

**Parameters:**
- `goal-id` (uint): Goal identifier

**Returns:** Success boolean

### Rewards

#### `claim-milestone-reward`
Claims rewards for reaching savings milestones.

**Parameters:**
- `goal-id` (uint): Goal identifier
- `milestone` (uint): Milestone percentage (25, 50, 75, or 100)

**Returns:** Reward amount (uint)

## Read-Only Functions

### Data Retrieval

#### `get-goal`
Retrieves complete goal information.

**Parameters:**
- `goal-id` (uint): Goal identifier

**Returns:** Goal data or none

#### `get-user-goals`
Gets user's goal summary and active goal list.

**Parameters:**
- `user` (principal): User address

**Returns:** User goal data or none

#### `get-user-savings`
Retrieves user's savings statistics.

**Parameters:**
- `user` (principal): User address

**Returns:** Savings statistics or none

#### `get-goal-contribution`
Gets contribution details for a specific user and goal.

**Parameters:**
- `goal-id` (uint): Goal identifier
- `contributor` (principal): Contributor address

**Returns:** Contribution data or none

#### `get-goal-milestones`
Retrieves milestone status for a goal.

**Parameters:**
- `goal-id` (uint): Goal identifier

**Returns:** Milestone data or none

#### `get-contract-stats`
Gets overall contract statistics.

**Returns:** 
```clarity
{
  total-goals: uint,
  total-savings: uint,
  contract-balance: uint,
  reward-pool: uint
}
```

#### `calculate-goal-progress`
Calculates goal completion progress.

**Parameters:**
- `goal-id` (uint): Goal identifier

**Returns:** 
```clarity
{
  percentage: uint,
  remaining: uint,
  completed: bool
}
```

## Admin Functions

### `add-to-reward-pool`
Adds funds to the reward pool (contract owner only).

**Parameters:**
- `amount` (uint): Amount to add in microSTX

### `emergency-withdraw`
Emergency withdrawal function (contract owner only).

**Parameters:**
- `recipient` (principal): Withdrawal recipient
- `amount` (uint): Withdrawal amount in microSTX

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-NOT-AUTHORIZED | Unauthorized access attempt |
| 101 | ERR-INVALID-AMOUNT | Invalid amount provided |
| 102 | ERR-GOAL-NOT-FOUND | Goal does not exist |
| 103 | ERR-GOAL-ALREADY-EXISTS | Goal already exists |
| 104 | ERR-INSUFFICIENT-BALANCE | Insufficient balance |
| 105 | ERR-GOAL-NOT-ACTIVE | Goal is not active |
| 106 | ERR-GOAL-ALREADY-COMPLETED | Goal already completed |
| 107 | ERR-INVALID-DEADLINE | Invalid deadline |
| 108 | ERR-DEADLINE-PASSED | Deadline has passed |
| 109 | ERR-CANNOT-WITHDRAW-BEFORE-DEADLINE | Early withdrawal not allowed |
| 110 | ERR-INVALID-MILESTONE | Invalid milestone |
| 111 | ERR-MILESTONE-NOT-REACHED | Milestone not reached |
| 112 | ERR-INVALID-INPUT | Invalid input provided |
| 113 | ERR-INVALID-GOAL-ID | Invalid goal ID |
| 114 | ERR-INVALID-STRING | Invalid string input |

## Events

The contract emits events for key actions:

### `goal-created`
```clarity
{
  event: "goal-created",
  goal-id: uint,
  creator: principal,
  title: string,
  target-amount: uint,
  deadline: uint
}
```

### `contribution-made`
```clarity
{
  event: "contribution-made",
  goal-id: uint,
  contributor: principal,
  amount: uint,
  new-total: uint,
  completed: bool
}
```

### `withdrawal-made`
```clarity
{
  event: "withdrawal-made",
  goal-id: uint,
  user: principal,
  amount: uint
}
```

### `milestone-reward-claimed`
```clarity
{
  event: "milestone-reward-claimed",
  goal-id: uint,
  user: principal,
  milestone: uint,
  reward: uint
}
```

### `goal-cancelled`
```clarity
{
  event: "goal-cancelled",
  goal-id: uint,
  creator: principal
}
```

## Usage Examples

### Creating a Travel Goal
```clarity
(contract-call? .save2travel create-travel-goal
  "Paris Vacation 2025"
  "Saving for a 2-week trip to Paris including flights and accommodation"
  u500000000 ;; 500 STX
  u1000 ;; deadline
  "Paris, France"
)
```

### Contributing to a Goal
```clarity
(contract-call? .save2travel contribute-to-goal
  u1 ;; goal-id
  u50000000 ;; 50 STX contribution
)
```

### Claiming Milestone Reward
```clarity
(contract-call? .save2travel claim-milestone-reward
  u1 ;; goal-id
  u25 ;; 25% milestone
)
```

## Security Considerations

1. **Input Validation**: All inputs are validated for type, range, and format
2. **Access Control**: Functions implement proper authorization checks
3. **Safe Math**: Overflow protection for arithmetic operations
4. **State Management**: Consistent state updates across all operations
5. **Emergency Features**: Admin emergency functions for critical situations