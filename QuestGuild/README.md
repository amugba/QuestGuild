# QuestGuild - Adventure Quest Registry System

A blockchain-based smart contract system for managing adventure quests between quest-givers and adventurers on the Stacks blockchain using Clarity.

## Overview

QuestGuild enables quest-givers to create and manage quests for adventurers, with built-in acceptance mechanisms, companion management, and quest lifecycle tracking. All quest data is stored immutably on-chain, ensuring transparency and trust between parties.

## Features

- **Quest Creation**: Quest-givers can register new quests with descriptions, designated adventurers, and reward information
- **Dual Acceptance System**: Both quest-givers and adventurers must accept quests before they become fully active
- **Companion Management**: Add up to 5 companions to fully accepted quests
- **Quest Tracking**: Track all quests associated with users
- **Quest Lifecycle**: Deactivate completed or cancelled quests
- **Admin Controls**: Contract owner can pause/unpause the system

## Contract Architecture

### Data Structures

#### Quest Data
```clarity
{
    quest-giver: principal,          // Creator of the quest
    adventurer: principal,           // Designated adventurer
    quest-description: string,       // Quest details (max 500 chars)
    creation-block: uint,            // Block height when created
    reward-info: string,             // Reward details (max 100 chars)
    accepted-by-giver: bool,         // Quest-giver acceptance status
    accepted-by-adventurer: bool,    // Adventurer acceptance status
    active: bool                     // Quest active status
}
```

### Storage Maps

- **quests**: Main quest registry (quest-id → quest data)
- **user-quests**: User quest associations (principal → list of quest IDs, max 10)
- **quest-companions**: Companion registry (quest-id → list of principals, max 5)

## Functions

### Read-Only Functions

#### `get-quest`
```clarity
(get-quest (quest-id uint))
```
Retrieves complete quest information by ID.

**Returns**: `(optional quest-data)`

#### `get-user-quests`
```clarity
(get-user-quests (user principal))
```
Returns all quest IDs associated with a user (as giver or adventurer).

**Returns**: `(list uint)`

#### `get-quest-companions`
```clarity
(get-quest-companions (quest-id uint))
```
Returns list of companions for a quest.

**Returns**: `(list principal)`

#### `get-quest-counter`
```clarity
(get-quest-counter)
```
Returns the total number of quests created.

**Returns**: `(response uint)`

#### `is-contract-paused`
```clarity
(is-contract-paused)
```
Checks if the contract is currently paused.

**Returns**: `(response bool)`

#### `is-quest-fully-accepted`
```clarity
(is-quest-fully-accepted (quest-id uint))
```
Checks if both parties have accepted the quest.

**Returns**: `(response bool)`

### Public Functions

#### `create-quest`
```clarity
(create-quest 
    (adventurer principal)
    (quest-description (string-utf8 500))
    (reward-info (string-utf8 100))
)
```
Creates a new quest with the sender as quest-giver.

**Parameters**:
- `adventurer`: Principal address of the designated adventurer
- `quest-description`: UTF-8 string describing the quest (max 500 chars)
- `reward-info`: UTF-8 string describing rewards (max 100 chars)

**Returns**: `(response uint)` - New quest ID on success

**Requirements**:
- Contract must not be paused
- Quest-giver cannot be the same as adventurer
- Automatically sets `accepted-by-giver` to true
- Adds quest to both users' quest lists

#### `accept-quest`
```clarity
(accept-quest (quest-id uint))
```
Allows quest members to accept their role in the quest.

**Parameters**:
- `quest-id`: ID of the quest to accept

**Returns**: `(response bool)`

**Requirements**:
- Contract must not be paused
- Caller must be either quest-giver or adventurer
- Cannot accept if already accepted
- Quest-giver acceptance is automatic on creation

#### `add-companion`
```clarity
(add-companion (quest-id uint) (companion principal))
```
Adds a companion to a fully accepted quest.

**Parameters**:
- `quest-id`: ID of the quest
- `companion`: Principal address of the companion to add

**Returns**: `(response bool)`

**Requirements**:
- Contract must not be paused
- Caller must be quest member
- Quest must be fully accepted by both parties
- Maximum 5 companions per quest

#### `deactivate-quest`
```clarity
(deactivate-quest (quest-id uint))
```
Marks a quest as inactive (completed or cancelled).

**Parameters**:
- `quest-id`: ID of the quest to deactivate

**Returns**: `(response bool)`

**Requirements**:
- Caller must be a quest member
- Quest must be currently active

#### `toggle-pause` (Admin Only)
```clarity
(toggle-pause)
```
Toggles the contract pause state.

**Returns**: `(response bool)` - New pause state

**Requirements**:
- Caller must be contract owner

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action requires contract owner privileges |
| u101 | `err-not-authorized` | Caller not authorized for this action |
| u102 | `err-already-registered` | Entity already registered |
| u103 | `err-not-found` | Quest or resource not found |
| u104 | `err-invalid-adventurer` | Invalid adventurer address |
| u105 | `err-already-accepted` | Quest already accepted by caller |
| u106 | `err-not-accepted` | Quest not fully accepted |

## Usage Examples

### Creating a Quest
```clarity
(contract-call? .quest-guild create-quest 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u"Retrieve the Sacred Amulet from Dragon's Peak"
    u"1000 gold pieces + legendary sword"
)
;; Returns: (ok u1)
```

### Accepting a Quest (as Adventurer)
```clarity
(contract-call? .quest-guild accept-quest u1)
;; Returns: (ok true)
```

### Adding a Companion
```clarity
(contract-call? .quest-guild add-companion 
    u1 
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
)
;; Returns: (ok true)
```

### Checking Quest Status
```clarity
(contract-call? .quest-guild get-quest u1)
;; Returns quest details

(contract-call? .quest-guild is-quest-fully-accepted u1)
;; Returns: (ok true) if both parties accepted
```

## Limitations

- Maximum 10 quests per user in the tracking list
- Maximum 5 companions per quest
- Quest description limited to 500 UTF-8 characters
- Reward info limited to 100 UTF-8 characters
- No built-in payment mechanism (rewards are informational)
- Once deactivated, quests cannot be reactivated

## Security Considerations

- Quest-giver and adventurer must be different addresses
- Only quest members can accept, deactivate, or add companions
- Companions can only be added after full acceptance
- Contract can be paused by owner in emergency situations
- All data is immutable once written (except acceptance flags and active status)

## Deployment

Deploy this contract to the Stacks blockchain using:
```bash
clarinet contract publish quest-guild
```

Ensure you have sufficient STX for deployment fees.

## Testing

Use Clarinet for local testing:
```bash
clarinet test
clarinet console
```