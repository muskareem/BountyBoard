# BountyBoard

A decentralized task bounty smart contract built on the Stacks blockchain. BountyBoard enables users to post bounties for tasks, allows community members to stake STX on bounties they believe will be completed, and facilitates reward distribution upon successful completion.

## Overview

BountyBoard creates a trustless marketplace for task completion. Bounty posters define tasks with reward thresholds, and stakers commit STX tokens to bounties they support. If a bounty reaches its funding threshold before expiration, the poster can claim the pooled stakes. If the threshold isn't met, stakers can reclaim their funds.

## How It Works

1. **Posting a Bounty**: A user creates a bounty by specifying a task name, description, reward threshold, and time limit (in blocks). No upfront payment is required from the poster.

2. **Staking**: Community members stake STX on bounties they want to see completed. Stakes are held by the contract until the bounty expires.

3. **Claiming Rewards**: After expiration, if the total staked amount meets or exceeds the reward threshold, the bounty poster can claim all staked funds.

4. **Reclaiming Stakes**: If the threshold isn't reached by expiration, stakers can withdraw their individual stakes.

## Contract Functions

### Read-Only Functions

**`get-bounty (bounty-id uint)`**
Returns the full bounty details for a given ID, including poster, task info, reward amount, expiration, total staked, and status flags.

**`get-stake (bounty-id uint) (staker principal)`**
Returns the amount a specific address has staked on a bounty. Returns `u0` if no stake exists.

**`get-poster-bounties (poster principal)`**
Returns a list of bounty IDs created by a specific address.

**`get-bounty-counter`**
Returns the current bounty counter, representing the total number of bounties created.

**`has-bounty-expired (bounty-id uint)`**
Returns `true` if the current block height has reached or passed the bounty's expiration.

**`is-threshold-reached (bounty-id uint)`**
Returns `true` if the total staked amount meets or exceeds the reward threshold.

### Public Functions

**`post-bounty (task-name (string-ascii 100)) (task-details (string-ascii 500)) (reward-amount uint) (time-limit uint)`**
Creates a new bounty. The `time-limit` is specified in blocks and added to the current block height to determine expiration. Returns the new bounty ID.

**`stake-on-bounty (bounty-id uint) (stake-amount uint)`**
Stakes STX on an active, non-expired bounty. The stake is transferred to the contract and recorded for the staker. Multiple stakes from the same address are cumulative.

**`claim-reward (bounty-id uint)`**
Called by the bounty poster after expiration to claim all staked funds. Requires the threshold to be met and the bounty to be unclaimed.

**`reclaim-stake (bounty-id uint)`**
Allows stakers to withdraw their funds after expiration if the threshold was not reached.

**`remove-bounty (bounty-id uint)`**
Allows the poster to deactivate a bounty that has received no stakes.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u200 | `err-admin-only` | Caller is not authorized (not the bounty poster) |
| u201 | `err-bounty-missing` | Bounty does not exist or is no longer available |
| u202 | `err-bounty-exists` | Reserved for future use |
| u203 | `err-time-expired` | Bounty has expired; staking is no longer allowed |
| u204 | `err-still-active` | Bounty has not yet expired |
| u205 | `err-threshold-not-reached` | Staking threshold not met; cannot claim reward |
| u206 | `err-threshold-reached` | Threshold was reached; stakes cannot be reclaimed |
| u207 | `err-invalid-stake` | Stake amount must be greater than zero |
| u208 | `err-no-stake-found` | No stake exists for the caller on this bounty |
| u209 | `err-transaction-failed` | STX transfer failed |
| u210 | `err-invalid-input` | Invalid input parameters |

## Data Structures

### Bounty Record

```clarity
{
  poster: principal,           ;; Address that created the bounty
  task-name: (string-ascii 100),
  task-details: (string-ascii 500),
  reward-amount: uint,         ;; Minimum threshold to reach
  expiration: uint,            ;; Block height when bounty expires
  total-staked: uint,          ;; Current total STX staked
  claimed: bool,               ;; Whether reward has been claimed
  available: bool              ;; Whether bounty is active
}
```

## Usage Examples

### Creating a Bounty

```clarity
(contract-call? .bountyboard post-bounty 
  "Build a landing page" 
  "Create a responsive landing page for our DeFi project with wallet connect functionality" 
  u1000000 
  u1440)
```

This creates a bounty with a 1 STX threshold (1,000,000 microSTX) that expires in approximately 1440 blocks (~10 days).

### Staking on a Bounty

```clarity
(contract-call? .bountyboard stake-on-bounty u0 u500000)
```

Stakes 0.5 STX on bounty ID 0.

### Claiming a Completed Bounty

```clarity
(contract-call? .bountyboard claim-reward u0)
```

### Reclaiming Stakes from an Unfunded Bounty

```clarity
(contract-call? .bountyboard reclaim-stake u0)
```

## Important Considerations

**Block-Based Timing**: Expiration is measured in Stacks blocks, not wall-clock time. Block times can vary, so plan accordingly.

**No Partial Claims**: The bounty poster receives all staked funds or nothing. There is no partial payout mechanism.

**Threshold Mechanics**: The reward amount serves as a minimum threshold. Stakers can collectively exceed this amount, and the poster receives the full total if successful.

**Immutable Stakes**: Once staked, funds cannot be withdrawn until the bounty expires, regardless of whether the threshold is met.

**Trust Model**: This contract does not verify task completion. The poster claims rewards based solely on threshold and timing conditions. Consider this a commitment mechanism rather than an escrow service.

## Limitations

- Maximum of 100 bounties tracked per poster address
- Task names limited to 100 ASCII characters
- Task details limited to 500 ASCII characters
- No built-in dispute resolution
- No mechanism for extending deadlines

