;; FlowGrid - Decentralized Esports Tournament Platform
;; A blockchain gaming ecosystem with skill-verified tournaments and dynamic rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-tournament-full (err u104))
(define-constant err-tournament-not-active (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-invalid-score (err u107))
(define-constant err-already-registered (err u108))
(define-constant err-tournament-ended (err u109))
(define-constant err-invalid-parameters (err u110))

;; Token multipliers (basis points)
(define-constant base-reward-multiplier u10000) ;; 100%
(define-constant skill-bonus-max u5000) ;; 50% max bonus
(define-constant flow-state-multiplier u15000) ;; 150% for flow state

;; Data Variables
(define-data-var tournament-counter uint u0)
(define-data-var player-counter uint u0)
(define-data-var base-entry-fee uint u1000000) ;; 1 STX in micro-STX
(define-data-var platform-fee-percentage uint u500) ;; 5%
(define-data-var governance-enabled bool false)

;; Data Maps

;; Player profiles with skill metrics
(define-map players
    principal
    {
        player-id: uint,
        elo-rating: uint,
        total-games: uint,
        total-wins: uint,
        total-earnings: uint,
        skill-level: uint,
        flow-tokens: uint,
        grid-tokens: uint,
        registration-block: uint
    }
)

;; Tournament structure
(define-map tournaments
    uint
    {
        tournament-id: uint,
        creator: principal,
        name: (string-ascii 50),
        max-players: uint,
        current-players: uint,
        entry-fee: uint,
        prize-pool: uint,
        status: (string-ascii 20),
        start-block: uint,
        end-block: uint,
        winner: (optional principal),
        difficulty-level: uint
    }
)

;; Tournament participants
(define-map tournament-participants
    { tournament-id: uint, player: principal }
    {
        registration-block: uint,
        entry-paid: uint,
        score: uint,
        rank: uint,
        reward-claimed: bool
    }
)

;; Game sessions for skill verification
(define-map game-sessions
    { tournament-id: uint, player: principal, session-id: uint }
    {
        start-block: uint,
        end-block: uint,
        performance-score: uint,
        difficulty-modifier: uint,
        flow-state-achieved: bool,
        verified: bool
    }
)

;; Governance proposals
(define-map governance-proposals
    uint
    {
        proposal-id: uint,
        proposer: principal,
        description: (string-ascii 200),
        votes-for: uint,
        votes-against: uint,
        status: (string-ascii 20),
        execution-block: uint
    }
)

;; Read-only functions

(define-read-only (get-player-profile (player principal))
    (ok (map-get? players player))
)

(define-read-only (get-tournament (tournament-id uint))
    (ok (map-get? tournaments tournament-id))
)

(define-read-only (get-tournament-participant (tournament-id uint) (player principal))
    (ok (map-get? tournament-participants { tournament-id: tournament-id, player: player }))
)

(define-read-only (get-player-elo (player principal))
    (ok (get elo-rating (default-to 
        { player-id: u0, elo-rating: u1000, total-games: u0, total-wins: u0, 
          total-earnings: u0, skill-level: u1, flow-tokens: u0, grid-tokens: u0,
          registration-block: u0 }
        (map-get? players player))))
)

(define-read-only (calculate-skill-multiplier (elo-rating uint))
    (let
        (
            (base-elo u1000)
            (elo-diff (if (> elo-rating base-elo)
                         (- elo-rating base-elo)
                         u0))
            (bonus-multiplier (/ (* elo-diff skill-bonus-max) u2000))
        )
        (ok (+ base-reward-multiplier (if (> bonus-multiplier skill-bonus-max)
                                          skill-bonus-max
                                          bonus-multiplier)))
    )
)

(define-read-only (get-tournament-count)
    (ok (var-get tournament-counter))
)

(define-read-only (get-player-count)
    (ok (var-get player-counter))
)

(define-read-only (is-governance-enabled)
    (ok (var-get governance-enabled))
)

;; Public functions

;; Register new player
(define-public (register-player)
    (let
        (
            (player tx-sender)
            (existing-player (map-get? players player))
        )
        (asserts! (is-none existing-player) err-already-exists)
        (let
            (
                (new-player-id (+ (var-get player-counter) u1))
            )
            (map-set players player
                {
                    player-id: new-player-id,
                    elo-rating: u1000,
                    total-games: u0,
                    total-wins: u0,
                    total-earnings: u0,
                    skill-level: u1,
                    flow-tokens: u0,
                    grid-tokens: u0,
                    registration-block: block-height
                }
            )
            (var-set player-counter new-player-id)
            (ok new-player-id)
        )
    )
)

;; Create tournament
(define-public (create-tournament (name (string-ascii 50)) (max-players uint) (entry-fee uint) (difficulty-level uint))
    (let
        (
            (creator tx-sender)
            (new-tournament-id (+ (var-get tournament-counter) u1))
        )
        (asserts! (> max-players u1) err-invalid-parameters)
        (asserts! (> entry-fee u0) err-invalid-parameters)
        (asserts! (<= difficulty-level u10) err-invalid-parameters)
        
        (map-set tournaments new-tournament-id
            {
                tournament-id: new-tournament-id,
                creator: creator,
                name: name,
                max-players: max-players,
                current-players: u0,
                entry-fee: entry-fee,
                prize-pool: u0,
                status: "registration",
                start-block: u0,
                end-block: u0,
                winner: none,
                difficulty-level: difficulty-level
            }
        )
        (var-set tournament-counter new-tournament-id)
        (ok new-tournament-id)
    )
)

;; Join tournament
(define-public (join-tournament (tournament-id uint))
    (let
        (
            (player tx-sender)
            (tournament (unwrap! (map-get? tournaments tournament-id) err-not-found))
            (player-profile (unwrap! (map-get? players player) err-not-found))
            (entry-fee (get entry-fee tournament))
            (existing-participant (map-get? tournament-participants { tournament-id: tournament-id, player: player }))
        )
        (asserts! (is-none existing-participant) err-already-registered)
        (asserts! (is-eq (get status tournament) "registration") err-tournament-not-active)
        (asserts! (< (get current-players tournament) (get max-players tournament)) err-tournament-full)
        
        ;; Transfer entry fee
        (try! (stx-transfer? entry-fee player (as-contract tx-sender)))
        
        ;; Register participant
        (map-set tournament-participants
            { tournament-id: tournament-id, player: player }
            {
                registration-block: block-height,
                entry-paid: entry-fee,
                score: u0,
                rank: u0,
                reward-claimed: false
            }
        )
        
        ;; Update tournament
        (map-set tournaments tournament-id
            (merge tournament {
                current-players: (+ (get current-players tournament) u1),
                prize-pool: (+ (get prize-pool tournament) entry-fee)
            })
        )
        
        (ok true)
    )
)

;; Start tournament
(define-public (start-tournament (tournament-id uint))
    (let
        (
            (tournament (unwrap! (map-get? tournaments tournament-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get creator tournament)) err-unauthorized)
        (asserts! (is-eq (get status tournament) "registration") err-tournament-not-active)
        (asserts! (>= (get current-players tournament) u2) err-invalid-parameters)
        
        (map-set tournaments tournament-id
            (merge tournament {
                status: "active",
                start-block: block-height
            })
        )
        (ok true)
    )
)

;; Submit game score
(define-public (submit-score (tournament-id uint) (score uint) (session-id uint))
    (let
        (
            (player tx-sender)
            (tournament (unwrap! (map-get? tournaments tournament-id) err-not-found))
            (participant (unwrap! (map-get? tournament-participants 
                { tournament-id: tournament-id, player: player }) err-not-found))
        )
        (asserts! (is-eq (get status tournament) "active") err-tournament-not-active)
        (asserts! (<= score u100000) err-invalid-score)
        
        ;; Record game session
        (map-set game-sessions
            { tournament-id: tournament-id, player: player, session-id: session-id }
            {
                start-block: block-height,
                end-block: (+ block-height u10),
                performance-score: score,
                difficulty-modifier: (get difficulty-level tournament),
                flow-state-achieved: (>= score u80000),
                verified: true
            }
        )
        
        ;; Update participant score
        (map-set tournament-participants
            { tournament-id: tournament-id, player: player }
            (merge participant { score: score })
        )
        
        (ok true)
    )
)

;; Complete tournament and distribute rewards
(define-public (complete-tournament (tournament-id uint) (winner principal))
    (let
        (
            (tournament (unwrap! (map-get? tournaments tournament-id) err-not-found))
            (participant (unwrap! (map-get? tournament-participants 
                { tournament-id: tournament-id, player: winner }) err-not-found))
            (prize-pool (get prize-pool tournament))
            (platform-fee (/ (* prize-pool (var-get platform-fee-percentage)) u10000))
            (winner-prize (- prize-pool platform-fee))
            (winner-profile (unwrap! (map-get? players winner) err-not-found))
        )
        (asserts! (is-eq tx-sender (get creator tournament)) err-unauthorized)
        (asserts! (is-eq (get status tournament) "active") err-tournament-not-active)
        
        ;; Transfer prize to winner
        (try! (as-contract (stx-transfer? winner-prize tx-sender winner)))
        
        ;; Update tournament status
        (map-set tournaments tournament-id
            (merge tournament {
                status: "completed",
                end-block: block-height,
                winner: (some winner)
            })
        )
        
        ;; Update winner's profile
        (map-set players winner
            (merge winner-profile {
                total-wins: (+ (get total-wins winner-profile) u1),
                total-earnings: (+ (get total-earnings winner-profile) winner-prize),
                total-games: (+ (get total-games winner-profile) u1),
                elo-rating: (+ (get elo-rating winner-profile) u50),
                grid-tokens: (+ (get grid-tokens winner-profile) winner-prize),
                flow-tokens: (+ (get flow-tokens winner-profile) u100)
            })
        )
        
        ;; Mark reward as claimed
        (map-set tournament-participants
            { tournament-id: tournament-id, player: winner }
            (merge participant { reward-claimed: true, rank: u1 })
        )
        
        (ok winner-prize)
    )
)

;; Update player ELO rating (admin function)
(define-public (update-player-elo (player principal) (new-elo uint))
    (let
        (
            (player-profile (unwrap! (map-get? players player) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set players player
            (merge player-profile { elo-rating: new-elo })
        )
        (ok true)
    )
)

;; Award FLOW governance tokens
(define-public (award-flow-tokens (player principal) (amount uint))
    (let
        (
            (player-profile (unwrap! (map-get? players player) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set players player
            (merge player-profile { 
                flow-tokens: (+ (get flow-tokens player-profile) amount)
            })
        )
        (ok true)
    )
)

;; Enable governance
(define-public (enable-governance)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set governance-enabled true)
        (ok true)
    )
)

;; Update base entry fee
(define-public (set-base-entry-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-fee u0) err-invalid-parameters)
        (var-set base-entry-fee new-fee)
        (ok true)
    )
)

;; Update platform fee percentage
(define-public (set-platform-fee (new-percentage uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-percentage u1000) err-invalid-parameters) ;; Max 10%
        (var-set platform-fee-percentage new-percentage)
        (ok true)
    )
)

;; Withdraw platform fees (owner only)
(define-public (withdraw-fees (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (try! (as-contract (stx-transfer? amount tx-sender recipient)))
        (ok true)
    )
)
