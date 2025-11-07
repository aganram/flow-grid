# FlowGrid - Decentralized Esports Tournament Platform

## Overview

FlowGrid is a revolutionary blockchain gaming ecosystem that transforms traditional esports into a decentralized, skill-verified tournament platform built on the Stacks blockchain using Clarity smart contracts. The platform enables players to compete in modular grid-based strategy games with provably fair mechanics, earning GRID tokens through demonstrated skill progression.

## Key Features

### 🎮 Core Gaming Features
- **Skill-Verified Tournaments**: Compete in tournaments with cryptographically verified performance metrics
- **Dynamic Reward System**: Earnings tied to measurable performance metrics and ELO ratings
- **Flow State Algorithm**: Performance-based difficulty adjustment with reward multipliers
- **Procedural Game Generation**: Unique tournament experiences with verifiable random functions

### 💰 Economic Model
- **Dual-Token System**: 
  - **GRID Tokens**: Economic value, earned through tournament prizes
  - **FLOW Tokens**: Governance weight, earned through consistent high-level play
- **Tournament Entry Fees**: Sustainable prize pool generation
- **Platform Fee**: 5% default platform fee for ecosystem sustainability
- **Prize Distribution**: Automated smart contract execution

### 🏆 Tournament Management
- **Tournament Creation**: Customizable tournaments with adjustable parameters
- **Player Registration**: Secure entry fee handling and participant tracking
- **Score Submission**: Verifiable game session recording
- **Automated Prize Distribution**: Trustless reward distribution to winners

### 📊 Player Progression
- **ELO Rating System**: Skill-based matchmaking and progression
- **Performance Tracking**: Comprehensive statistics (games played, wins, earnings)
- **Skill Levels**: Progressive difficulty tiers based on player performance
- **Achievement System**: Flow State detection for exceptional performance

### 🗳️ Governance (Optional)
- **Community-Driven**: FLOW token holders participate in platform decisions
- **Proposal System**: Submit and vote on platform improvements
- **Decentralized Control**: Transition from admin to community governance

## Smart Contract Architecture

### Constants

```clarity
;; Core system constants
contract-owner: Principal who deployed the contract
base-reward-multiplier: u10000 (100% base rewards)
skill-bonus-max: u5000 (50% maximum skill bonus)
flow-state-multiplier: u15000 (150% for flow state achievement)

;; Error codes
err-owner-only: u100
err-not-found: u101
err-already-exists: u102
err-insufficient-balance: u103
err-tournament-full: u104
err-tournament-not-active: u105
err-unauthorized: u106
err-invalid-score: u107
err-already-registered: u108
err-tournament-ended: u109
err-invalid-parameters: u110
```

### Data Structures

#### Player Profile
```clarity
{
    player-id: uint,              // Unique player identifier
    elo-rating: uint,             // Current ELO rating (starts at 1000)
    total-games: uint,            // Total games played
    total-wins: uint,             // Total tournament victories
    total-earnings: uint,         // Lifetime earnings in micro-STX
    skill-level: uint,            // Current skill tier
    flow-tokens: uint,            // Governance token balance
    grid-tokens: uint,            // Economic token balance
    registration-block: uint      // Block height at registration
}
```

#### Tournament Structure
```clarity
{
    tournament-id: uint,          // Unique tournament identifier
    creator: principal,           // Tournament creator address
    name: string-ascii 50,        // Tournament name
    max-players: uint,            // Maximum participant capacity
    current-players: uint,        // Current registered players
    entry-fee: uint,              // Entry fee in micro-STX
    prize-pool: uint,             // Total accumulated prize pool
    status: string-ascii 20,      // "registration", "active", "completed"
    start-block: uint,            // Tournament start block
    end-block: uint,              // Tournament end block
    winner: optional principal,   // Winner address (if completed)
    difficulty-level: uint        // Game difficulty (1-10)
}
```

#### Tournament Participant
```clarity
{
    registration-block: uint,     // Registration timestamp
    entry-paid: uint,             // Amount paid for entry
    score: uint,                  // Final game score
    rank: uint,                   // Final tournament rank
    reward-claimed: bool          // Prize claim status
}
```

#### Game Session
```clarity
{
    start-block: uint,            // Session start block
    end-block: uint,              // Session end block
    performance-score: uint,      // Achieved score
    difficulty-modifier: uint,    // Applied difficulty level
    flow-state-achieved: bool,    // Flow state detection (score >= 80000)
    verified: bool                // Verification status
}
```

## Function Reference

### Read-Only Functions

#### `get-player-profile`
```clarity
(get-player-profile (player principal))
```
Returns the complete profile for a given player address.

**Parameters:**
- `player`: Principal address of the player

**Returns:** `(ok (optional player-profile))`

---

#### `get-tournament`
```clarity
(get-tournament (tournament-id uint))
```
Retrieves tournament details by ID.

**Parameters:**
- `tournament-id`: Unique tournament identifier

**Returns:** `(ok (optional tournament))`

---

#### `get-tournament-participant`
```clarity
(get-tournament-participant (tournament-id uint) (player principal))
```
Gets participant data for a specific player in a tournament.

**Parameters:**
- `tournament-id`: Tournament identifier
- `player`: Player principal address

**Returns:** `(ok (optional participant-data))`

---

#### `get-player-elo`
```clarity
(get-player-elo (player principal))
```
Returns the current ELO rating for a player.

**Parameters:**
- `player`: Player principal address

**Returns:** `(ok uint)` - ELO rating (default 1000 for new players)

---

#### `calculate-skill-multiplier`
```clarity
(calculate-skill-multiplier (elo-rating uint))
```
Calculates reward multiplier based on ELO rating.

**Parameters:**
- `elo-rating`: Current player ELO rating

**Returns:** `(ok uint)` - Multiplier in basis points (10000 = 100%)

**Formula:**
- Base multiplier: 10000 (100%)
- Bonus calculation: `(elo - 1000) / 2000 * 5000`
- Maximum bonus: 5000 (50%)
- Maximum total multiplier: 15000 (150%)

---

#### `get-tournament-count`
```clarity
(get-tournament-count)
```
Returns total number of tournaments created.

**Returns:** `(ok uint)`

---

#### `get-player-count`
```clarity
(get-player-count)
```
Returns total number of registered players.

**Returns:** `(ok uint)`

---

#### `is-governance-enabled`
```clarity
(is-governance-enabled)
```
Checks if community governance is active.

**Returns:** `(ok bool)`

---

### Public Functions

#### `register-player`
```clarity
(register-player)
```
Registers a new player on the platform.

**Transaction Sender:** The player to register

**Returns:** `(ok uint)` - New player ID

**Errors:**
- `err-already-exists`: Player already registered

**Effects:**
- Creates new player profile with default values
- Assigns unique player ID
- Sets initial ELO to 1000

---

#### `create-tournament`
```clarity
(create-tournament (name string-ascii 50) (max-players uint) (entry-fee uint) (difficulty-level uint))
```
Creates a new tournament.

**Parameters:**
- `name`: Tournament name (max 50 characters)
- `max-players`: Maximum number of participants (minimum 2)
- `entry-fee`: Entry fee in micro-STX (minimum 1)
- `difficulty-level`: Game difficulty level (1-10)

**Transaction Sender:** Tournament creator

**Returns:** `(ok uint)` - New tournament ID

**Errors:**
- `err-invalid-parameters`: Invalid tournament parameters

**Effects:**
- Creates tournament in "registration" status
- Initializes empty prize pool
- Assigns unique tournament ID

---

#### `join-tournament`
```clarity
(join-tournament (tournament-id uint))
```
Registers player for a tournament and pays entry fee.

**Parameters:**
- `tournament-id`: Target tournament ID

**Transaction Sender:** Player joining tournament

**Returns:** `(ok bool)`

**Errors:**
- `err-not-found`: Tournament or player not found
- `err-already-registered`: Player already joined
- `err-tournament-not-active`: Tournament not in registration phase
- `err-tournament-full`: Tournament reached max capacity

**Effects:**
- Transfers entry fee from player to contract
- Registers participant
- Updates tournament player count and prize pool

**Requirements:**
- Player must be registered
- Tournament must be in "registration" status
- Tournament must not be full
- Player must not be already registered

---

#### `start-tournament`
```clarity
(start-tournament (tournament-id uint))
```
Starts a tournament, transitioning from registration to active phase.

**Parameters:**
- `tournament-id`: Tournament to start

**Transaction Sender:** Tournament creator

**Returns:** `(ok bool)`

**Errors:**
- `err-not-found`: Tournament not found
- `err-unauthorized`: Caller is not tournament creator
- `err-tournament-not-active`: Tournament not in registration status
- `err-invalid-parameters`: Fewer than 2 players registered

**Effects:**
- Changes tournament status to "active"
- Records start block height

**Requirements:**
- Must be called by tournament creator
- Tournament must have at least 2 players
- Tournament must be in "registration" status

---

#### `submit-score`
```clarity
(submit-score (tournament-id uint) (score uint) (session-id uint))
```
Submits a game score for verification.

**Parameters:**
- `tournament-id`: Active tournament ID
- `score`: Performance score (0-100000)
- `session-id`: Unique session identifier

**Transaction Sender:** Player submitting score

**Returns:** `(ok bool)`

**Errors:**
- `err-not-found`: Tournament or participant not found
- `err-tournament-not-active`: Tournament not in active status
- `err-invalid-score`: Score exceeds maximum (100000)

**Effects:**
- Records game session with performance metrics
- Updates participant score
- Detects flow state if score >= 80000
- Marks session as verified

**Requirements:**
- Tournament must be active
- Player must be registered participant
- Score must be valid (0-100000)

---

#### `complete-tournament`
```clarity
(complete-tournament (tournament-id uint) (winner principal))
```
Completes tournament and distributes prizes to winner.

**Parameters:**
- `tournament-id`: Tournament to complete
- `winner`: Winning player's principal address

**Transaction Sender:** Tournament creator

**Returns:** `(ok uint)` - Prize amount awarded to winner

**Errors:**
- `err-not-found`: Tournament or winner not found
- `err-unauthorized`: Caller is not tournament creator
- `err-tournament-not-active`: Tournament not in active status

**Effects:**
- Transfers prize to winner (minus platform fee)
- Updates tournament status to "completed"
- Records winner and end block
- Updates winner's profile:
  - Increments total wins
  - Adds earnings
  - Increases ELO by 50 points
  - Awards GRID and FLOW tokens
- Marks reward as claimed

**Platform Fee:**
- Default: 5% of prize pool
- Remainder goes to winner

**Requirements:**
- Must be called by tournament creator
- Tournament must be active
- Winner must be registered participant

---

#### `update-player-elo`
```clarity
(update-player-elo (player principal) (new-elo uint))
```
Updates a player's ELO rating (admin only).

**Parameters:**
- `player`: Player principal address
- `new-elo`: New ELO rating value

**Transaction Sender:** Contract owner

**Returns:** `(ok bool)`

**Errors:**
- `err-owner-only`: Caller is not contract owner
- `err-not-found`: Player not found

**Effects:**
- Updates player's ELO rating

---

#### `award-flow-tokens`
```clarity
(award-flow-tokens (player principal) (amount uint))
```
Awards FLOW governance tokens to a player (admin only).

**Parameters:**
- `player`: Player principal address
- `amount`: Number of FLOW tokens to award

**Transaction Sender:** Contract owner

**Returns:** `(ok bool)`

**Errors:**
- `err-owner-only`: Caller is not contract owner
- `err-not-found`: Player not found

**Effects:**
- Increases player's FLOW token balance

---

#### `enable-governance`
```clarity
(enable-governance)
```
Enables community governance features (admin only).

**Transaction Sender:** Contract owner

**Returns:** `(ok bool)`

**Errors:**
- `err-owner-only`: Caller is not contract owner

**Effects:**
- Sets governance-enabled flag to true

---

#### `set-base-entry-fee`
```clarity
(set-base-entry-fee (new-fee uint))
```
Updates the default entry fee (admin only).

**Parameters:**
- `new-fee`: New base entry fee in micro-STX

**Transaction Sender:** Contract owner

**Returns:** `(ok bool)`

**Errors:**
- `err-owner-only`: Caller is not contract owner
- `err-invalid-parameters`: Fee is zero

---

#### `set-platform-fee`
```clarity
(set-platform-fee (new-percentage uint))
```
Updates platform fee percentage (admin only).

**Parameters:**
- `new-percentage`: New percentage in basis points (max 1000 = 10%)

**Transaction Sender:** Contract owner

**Returns:** `(ok bool)`

**Errors:**
- `err-owner-only`: Caller is not contract owner
- `err-invalid-parameters`: Percentage exceeds 10%

---

#### `withdraw-fees`
```clarity
(withdraw-fees (amount uint) (recipient principal))
```
Withdraws accumulated platform fees (admin only).

**Parameters:**
- `amount`: Amount to withdraw in micro-STX
- `recipient`: Recipient principal address

**Transaction Sender:** Contract owner

**Returns:** `(ok bool)`

**Errors:**
- `err-owner-only`: Caller is not contract owner

**Effects:**
- Transfers specified amount to recipient

---

## Usage Examples

### Player Registration
```clarity
;; Register as a new player
(contract-call? .flowgrid register-player)
;; Returns: (ok u1) - Player ID
```

### Creating a Tournament
```clarity
;; Create a tournament with 8 max players, 1 STX entry fee, difficulty 5
(contract-call? .flowgrid create-tournament 
    "Championship Season 1" 
    u8 
    u1000000 
    u5)
;; Returns: (ok u1) - Tournament ID
```

### Joining a Tournament
```clarity
;; Join tournament ID 1
(contract-call? .flowgrid join-tournament u1)
;; Transfers 1 STX entry fee and registers player
;; Returns: (ok true)
```

### Starting a Tournament
```clarity
;; Tournament creator starts the tournament
(contract-call? .flowgrid start-tournament u1)
;; Changes status from "registration" to "active"
;; Returns: (ok true)
```

### Submitting Scores
```clarity
;; Submit score of 85000 for tournament 1, session 1
(contract-call? .flowgrid submit-score u1 u85000 u1)
;; Records performance and detects flow state (score >= 80000)
;; Returns: (ok true)
```

### Completing a Tournament
```clarity
;; Tournament creator declares winner and distributes prizes
(contract-call? .flowgrid complete-tournament 
    u1 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Transfers prize to winner, updates stats
;; Returns: (ok u950000) - Prize amount after 5% platform fee
```

### Querying Player Stats
```clarity
;; Get player profile
(contract-call? .flowgrid get-player-profile 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get player's ELO rating
(contract-call? .flowgrid get-player-elo 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Calculate reward multiplier for ELO 1500
(contract-call? .flowgrid calculate-skill-multiplier u1500)
;; Returns: (ok u11250) - 112.5% multiplier
```

### Querying Tournament Data
```clarity
;; Get tournament details
(contract-call? .flowgrid get-tournament u1)

;; Get participant information
(contract-call? .flowgrid get-tournament-participant 
    u1 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total tournament count
(contract-call? .flowgrid get-tournament-count)
```

## Economic Model

### Entry Fees and Prize Distribution
- Players pay entry fees in STX when joining tournaments
- Entry fees accumulate in tournament prize pool
- Platform fee (default 5%) deducted on tournament completion
- Remaining prize pool distributed to winner
- Winner receives both STX prize and FLOW tokens

### Token Economics

#### GRID Tokens (Economic Value)
- Earned through tournament prizes
- Represents player earnings
- Can be tracked for leaderboards and statistics
- Future: May be tradeable or stakeable

#### FLOW Tokens (Governance Weight)
- Earned through consistent high-level play
- Awarded for tournament victories
- Bonus for achieving flow state (score >= 80000)
- Used for platform governance voting
- Cannot be purchased, only earned

### Skill-Based Rewards
Reward multipliers are calculated based on ELO rating:

```
Base Multiplier: 100%
Skill Bonus: (ELO - 1000) / 2000 * 50%
Max Total Multiplier: 150%

Examples:
ELO 1000: 100% (no bonus)
ELO 1500: 112.5% bonus
ELO 2000: 125% bonus
ELO 3000: 150% bonus (capped)
```

### Platform Sustainability
- 5% platform fee on all tournament prizes
- Fees used for:
  - Development and maintenance
  - Marketing and community growth
  - Governance token rewards
  - Infrastructure costs

## Tournament Lifecycle

### Phase 1: Registration
1. Tournament creator calls `create-tournament`
2. Players call `join-tournament` and pay entry fee
3. Entry fees accumulate in prize pool
4. Creator monitors participant count

### Phase 2: Active Competition
1. Creator calls `start-tournament` when ready
2. Players compete in games
3. Players call `submit-score` with performance data
4. System verifies scores and detects flow states
5. Multiple game sessions can be recorded per tournament

### Phase 3: Completion
1. Creator determines winner based on scores
2. Creator calls `complete-tournament` with winner address
3. Smart contract:
   - Calculates platform fee
   - Transfers prize to winner
   - Updates winner's stats and tokens
   - Updates tournament status
4. Tournament marked as completed

## Security Considerations

### Access Control
- Contract owner functions protected by `err-owner-only` check
- Tournament operations restricted to creators
- Player-specific actions require tx-sender validation

### Validation
- All inputs validated for reasonable ranges
- Score maximum of 100,000 prevents overflow
- ELO ratings and token amounts use uint for safety
- Tournament capacity limits prevent DoS

### Financial Safety
- Entry fees transferred immediately to contract
- Prize distribution atomic with tournament completion
- Platform fees calculated before prize transfer
- No reentrancy vulnerabilities in transfer logic

## Development Roadmap

### Current Features (v1.0)
✅ Player registration and profiles  
✅ Tournament creation and management  
✅ Score submission and verification  
✅ Prize distribution system  
✅ ELO rating system  
✅ Dual token model (GRID/FLOW)  
✅ Platform fee mechanism  

### Future Enhancements
- 🔄 Automated matchmaking based on ELO
- 🔄 Multi-winner tournament formats
- 🔄 NFT cosmetics and achievements
- 🔄 Advanced governance with proposal voting
- 🔄 Integration with Layer 2 for game state
- 🔄 zk-SNARK skill verification
- 🔄 Leaderboards and seasonal rankings
- 🔄 Team tournaments and clan systems
- 🔄 Spectator modes and streaming integration
- 🔄 Cross-chain bridge for other blockchain games

## Testing Guidelines

### Unit Testing Scenarios
1. **Player Registration**
   - Successful registration
   - Duplicate registration prevention
   - Profile data integrity

2. **Tournament Management**
   - Tournament creation with valid parameters
   - Invalid parameter rejection
   - Tournament lifecycle state transitions

3. **Entry and Participation**
   - Successful tournament joining
   - Entry fee transfers
   - Capacity limit enforcement
   - Duplicate registration prevention

4. **Score Submission**
   - Valid score recording
   - Invalid score rejection
   - Flow state detection
   - Session verification

5. **Prize Distribution**
   - Correct prize calculations
   - Platform fee deductions
   - Winner profile updates
   - Token awards

6. **Admin Functions**
   - Access control enforcement
   - Parameter updates
   - Fee withdrawals

### Integration Testing
- Multi-player tournament flows
- Concurrent tournament operations
- Edge case handling (1 player, max players)
- Fee calculation accuracy
- Token balance tracking

## Deployment Instructions

### Prerequisites
- Clarinet CLI installed
- Stacks wallet with testnet STX
- Node.js for testing scripts (optional)

### Deployment Steps

1. **Initialize Clarinet Project**
```bash
clarinet new flowgrid-project
cd flowgrid-project
```

2. **Add Contract**
```bash
cp flowgrid.clar contracts/
```

3. **Configure Deployment**
Edit `settings/Devnet.toml` or `settings/Testnet.toml`

4. **Deploy to Testnet**
```bash
clarinet deploy --testnet
```

5. **Verify Deployment**
```bash
clarinet console
```

### Post-Deployment Configuration

1. **Set Platform Parameters**
```clarity
(contract-call? .flowgrid set-platform-fee u500) ;; 5%
(contract-call? .flowgrid set-base-entry-fee u1000000) ;; 1 STX
```

2. **Enable Governance** (when ready)
```clarity
(contract-call? .flowgrid enable-governance)


**FlowGrid** - Transforming Gaming Through Blockchain Innovation 🎮⚡
