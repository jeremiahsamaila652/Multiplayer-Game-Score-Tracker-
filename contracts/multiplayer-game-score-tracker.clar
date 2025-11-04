(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-game-state (err u103))
(define-constant err-not-authorized (err u104))
(define-constant err-game-full (err u105))
(define-constant err-already-joined (err u106))
(define-constant err-game-not-active (err u107))
(define-constant err-invalid-score (err u108))
(define-constant err-tournament-not-found (err u109))
(define-constant err-invalid-tournament-state (err u110))
(define-constant err-tournament-full (err u111))
(define-constant err-invalid-round (err u112))
(define-constant err-already-spectating (err u113))
(define-constant err-not-spectating (err u114))
(define-constant err-achievement-not-found (err u115))
(define-constant err-achievement-already-unlocked (err u116))
(define-constant err-invalid-rating (err u117))
(define-constant err-rating-not-found (err u118))
(define-constant err-challenge-not-found (err u119))
(define-constant err-challenge-expired (err u120))
(define-constant err-challenge-already-responded (err u121))
(define-constant err-cannot-challenge-self (err u122))
(define-constant err-invalid-expiration (err u123))

(define-constant err-name-invalid (err u130))
(define-constant err-name-taken (err u131))
(define-constant err-name-not-found (err u132))
(define-constant err-name-already-set (err u133))

(define-map player-names
  principal
  (string-ascii 40)
)

(define-map name-owners
  (string-ascii 40)
  principal
)

(define-public (claim-name (name (string-ascii 40)))
  (begin
    (asserts! (> (len name) u0) err-name-invalid)
    (asserts! (is-none (map-get? name-owners name)) err-name-taken)
    (asserts! (is-none (map-get? player-names tx-sender)) err-name-already-set)
    (map-set player-names tx-sender name)
    (map-set name-owners name tx-sender)
    (ok true)
  )
)

(define-public (rename (new-name (string-ascii 40)))
  (let
    (
      (current-name (unwrap! (map-get? player-names tx-sender) err-name-not-found))
    )
    (asserts! (> (len new-name) u0) err-name-invalid)
    (asserts! (is-none (map-get? name-owners new-name)) err-name-taken)
    (map-delete name-owners current-name)
    (map-set player-names tx-sender new-name)
    (map-set name-owners new-name tx-sender)
    (ok true)
  )
)

(define-public (release-name)
  (let
    (
      (current-name (unwrap! (map-get? player-names tx-sender) err-name-not-found))
    )
    (map-delete player-names tx-sender)
    (map-delete name-owners current-name)
    (ok true)
  )
)

(define-read-only (resolve-name (name (string-ascii 40)))
  (map-get? name-owners name)
)

(define-read-only (get-my-name)
  (map-get? player-names tx-sender)
)

(define-data-var next-game-id uint u1)
(define-data-var next-tournament-id uint u1)
(define-data-var next-challenge-id uint u1)

(define-map games
  uint
  {
    creator: principal,
    name: (string-ascii 50),
    max-players: uint,
    current-players: uint,
    state: (string-ascii 10),
    created-at: uint,
    ended-at: (optional uint),
    winner: (optional principal)
  }
)

(define-map game-players
  { game-id: uint, player: principal }
  {
    score: uint,
    joined-at: uint,
    last-updated: uint
  }
)

(define-map player-games
  principal
  (list 50 uint)
)

(define-map game-leaderboard
  uint
  (list 20 { player: principal, score: uint })
)

(define-map tournaments
  uint
  {
    creator: principal,
    name: (string-ascii 50),
    max-participants: uint,
    current-participants: uint,
    state: (string-ascii 10),
    format: (string-ascii 15),
    current-round: uint,
    total-rounds: uint,
    created-at: uint,
    started-at: (optional uint),
    ended-at: (optional uint),
    champion: (optional principal)
  }
)

(define-map tournament-participants
  { tournament-id: uint, participant: principal }
  {
    joined-at: uint,
    current-round: uint,
    total-wins: uint,
    eliminated: bool
  }
)

(define-map tournament-games
  uint
  {
    tournament-id: uint,
    round: uint,
    game-ids: (list 10 uint)
  }
)

(define-map tournament-brackets
  { tournament-id: uint, round: uint }
  (list 16 { player1: principal, player2: principal, winner: (optional principal), game-id: (optional uint) })
)

(define-map game-spectators
  { game-id: uint, spectator: principal }
  {
    joined-at: uint,
    last-active: uint
  }
)

(define-map game-spectator-count
  uint
  uint
)

(define-map achievements
  uint
  {
    name: (string-ascii 50),
    description: (string-ascii 100),
    category: (string-ascii 20),
    requirement-type: (string-ascii 20),
    requirement-value: uint,
    points: uint,
    is-active: bool
  }
)

(define-map player-achievements
  { player: principal, achievement-id: uint }
  {
    unlocked-at: uint,
    progress: uint
  }
)

(define-map player-achievement-stats
  principal
  {
    total-points: uint,
    total-unlocked: uint,
    games-won: uint,
    games-played: uint,
    highest-score: uint,
    total-score: uint
  }
)

(define-data-var next-achievement-id uint u1)

(define-map player-ratings
  principal
  {
    current-rating: uint,
    peak-rating: uint,
    games-played: uint,
    wins: uint,
    losses: uint,
    win-streak: uint,
    longest-streak: uint,
    last-updated: uint,
    skill-tier: (string-ascii 15)
  }
)

(define-map rating-history
  { player: principal, game-id: uint }
  {
    rating-before: uint,
    rating-after: uint,
    rating-change: int,
    opponent-rating: uint,
    result: (string-ascii 10)
  }
)

(define-map skill-tier-thresholds
  (string-ascii 15)
  {
    min-rating: uint,
    max-rating: uint,
    tier-index: uint
  }
)

(define-map player-challenges
  uint
  {
    challenger: principal,
    opponent: principal,
    game-name: (string-ascii 50),
    max-players: uint,
    created-at: uint,
    expires-at: uint,
    status: (string-ascii 15),
    created-game-id: (optional uint),
    responded-at: (optional uint)
  }
)

(define-map player-active-challenges
  principal
  (list 10 uint)
)

(define-map player-challenge-history
  principal
  {
    total-sent: uint,
    total-received: uint,
    total-accepted: uint,
    total-declined: uint,
    total-expired: uint
  }
)

(define-public (create-game (name (string-ascii 50)) (max-players uint))
  (let
    (
      (game-id (var-get next-game-id))
      (current-block stacks-block-height)
    )
    (asserts! (> max-players u1) err-invalid-game-state)
    (asserts! (<= max-players u20) err-invalid-game-state)
    (asserts! (> (len name) u0) err-invalid-game-state)
    
    (map-set games game-id {
      creator: tx-sender,
      name: name,
      max-players: max-players,
      current-players: u0,
      state: "created",
      created-at: current-block,
      ended-at: none,
      winner: none
    })
    
    (map-set game-spectator-count game-id u0)
    (var-set next-game-id (+ game-id u1))
    (ok game-id)
  )
)

(define-public (join-game (game-id uint))
  (let
    (
      (game (unwrap! (map-get? games game-id) err-not-found))
      (current-block stacks-block-height)
      (existing-entry (map-get? game-players { game-id: game-id, player: tx-sender }))
      (player-game-list (default-to (list) (map-get? player-games tx-sender)))
    )
    (asserts! (is-none existing-entry) err-already-joined)
    (asserts! (is-eq (get state game) "created") err-invalid-game-state)
    (asserts! (< (get current-players game) (get max-players game)) err-game-full)
    
    (map-set game-players 
      { game-id: game-id, player: tx-sender }
      {
        score: u0,
        joined-at: current-block,
        last-updated: current-block
      }
    )
    
    (map-set games game-id 
      (merge game { current-players: (+ (get current-players game) u1) })
    )
    
    (map-set player-games tx-sender 
      (unwrap! (as-max-len? (append player-game-list game-id) u50) err-invalid-game-state)
    )
    
    (ok true)
  )
)

(define-public (start-game (game-id uint))
  (let
    (
      (game (unwrap! (map-get? games game-id) err-not-found))
    )
    (asserts! (is-eq (get creator game) tx-sender) err-not-authorized)
    (asserts! (is-eq (get state game) "created") err-invalid-game-state)
    (asserts! (>= (get current-players game) u2) err-invalid-game-state)
    
    (map-set games game-id 
      (merge game { state: "active" })
    )
    
    (ok true)
  )
)

(define-public (submit-score (game-id uint) (score uint))
  (let
    (
      (game (unwrap! (map-get? games game-id) err-not-found))
      (player-entry (unwrap! (map-get? game-players { game-id: game-id, player: tx-sender }) err-not-authorized))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get state game) "active") err-game-not-active)
    (asserts! (<= score u1000000) err-invalid-score)
    
    (map-set game-players 
      { game-id: game-id, player: tx-sender }
      (merge player-entry { 
        score: score,
        last-updated: current-block
      })
    )
    
    (try! (update-leaderboard game-id tx-sender score))
    
    (ok true)
  )
)

(define-public (end-game (game-id uint))
  (let
    (
      (game (unwrap! (map-get? games game-id) err-not-found))
      (leaderboard (default-to (list) (map-get? game-leaderboard game-id)))
      (winner-principal (if (> (len leaderboard) u0)
                          (some (get player (unwrap! (element-at leaderboard u0) err-not-found)))
                          none))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get creator game) tx-sender) err-not-authorized)
    (asserts! (is-eq (get state game) "active") err-invalid-game-state)
    
    (map-set games game-id 
      (merge game { 
        state: "ended",
        ended-at: (some current-block),
        winner: winner-principal
      })
    )
    
    (try! (update-all-players-stats game-id leaderboard winner-principal))
    (ok winner-principal)
  )
)

(define-private (update-leaderboard (game-id uint) (player principal) (score uint))
  (let
    (
      (current-leaderboard (default-to (list) (map-get? game-leaderboard game-id)))
      (new-entry { player: player, score: score })
      (filtered-leaderboard (filter remove-player-entry current-leaderboard))
      (updated-leaderboard (sort-leaderboard (unwrap! (as-max-len? (append filtered-leaderboard new-entry) u20) err-invalid-game-state)))
    )
    (map-set game-leaderboard game-id updated-leaderboard)
    (ok true)
  )
)

(define-private (remove-player-entry (entry { player: principal, score: uint }))
  (not (is-eq (get player entry) tx-sender))
)

(define-private (sort-leaderboard (leaderboard (list 20 { player: principal, score: uint })))
  leaderboard
)

(define-private (compare-scores (a { player: principal, score: uint }) (b { player: principal, score: uint }))
  (> (get score a) (get score b))
)

(define-read-only (get-game (game-id uint))
  (map-get? games game-id)
)

(define-read-only (get-player-score (game-id uint) (player principal))
  (map-get? game-players { game-id: game-id, player: player })
)

(define-read-only (get-game-leaderboard (game-id uint))
  (map-get? game-leaderboard game-id)
)

(define-read-only (get-player-games (player principal))
  (map-get? player-games player)
)

(define-read-only (get-total-games)
  (- (var-get next-game-id) u1)
)

;; (define-read-only (get-active-games)
;;   (let
;;     (
;;       (total-games (get-total-games))
;;       (game-ids (generate-sequence u1 total-games))
;;     )
;;     (filter (as-contract is-game-active) game-ids)
;;   )
;; )

;; (define-private (generate-sequence (start uint) (end uint))
;;   (let
;;     (
;;       (result (fold
;;         (lambda (acc i) (unwrap-panic (as-max-len? (append acc i) u100)))
;;         (list)
;;         (range start (+ end u1))
;;       ))
;;     )
;;     result
;;   )
;; )

(define-private (is-game-active (game-id uint))
  (match (map-get? games game-id)
    game (is-eq (get state game) "active")
    false
  )
)

(define-read-only (get-game-stats (game-id uint))
  (let
    (
      (game (unwrap! (map-get? games game-id) err-not-found))
      (leaderboard (default-to (list) (map-get? game-leaderboard game-id)))
      (highest-score (if (> (len leaderboard) u0)
                       (some (get score (unwrap! (element-at leaderboard u0) err-not-found)))
                       none))
      (total-submissions (len leaderboard))
      (spectator-count (default-to u0 (map-get? game-spectator-count game-id)))
    )
    (ok {
      game-info: game,
      highest-score: highest-score,
      total-submissions: total-submissions,
      spectator-count: spectator-count,
      leaderboard: leaderboard
    })
  )
)

(define-public (leave-game (game-id uint))
  (let
    (
      (game (unwrap! (map-get? games game-id) err-not-found))
      (player-entry (unwrap! (map-get? game-players { game-id: game-id, player: tx-sender }) err-not-authorized))
    )
    (asserts! (or (is-eq (get state game) "created") (is-eq (get state game) "active")) err-invalid-game-state)
    
    (map-delete game-players { game-id: game-id, player: tx-sender })
    
    (map-set games game-id 
      (merge game { current-players: (- (get current-players game) u1) })
    )
    
    (ok true)
  )
)

(define-public (create-tournament (name (string-ascii 50)) (max-participants uint) (format (string-ascii 15)))
  (let
    (
      (tournament-id (var-get next-tournament-id))
      (current-block stacks-block-height)
      (rounds (calculate-tournament-rounds max-participants format))
    )
    (asserts! (> max-participants u1) err-invalid-tournament-state)
    (asserts! (<= max-participants u16) err-invalid-tournament-state)
    (asserts! (> (len name) u0) err-invalid-tournament-state)
    (asserts! (or (is-eq format "elimination") (is-eq format "round-robin")) err-invalid-tournament-state)
    
    (map-set tournaments tournament-id {
      creator: tx-sender,
      name: name,
      max-participants: max-participants,
      current-participants: u0,
      state: "created",
      format: format,
      current-round: u1,
      total-rounds: rounds,
      created-at: current-block,
      started-at: none,
      ended-at: none,
      champion: none
    })
    
    (var-set next-tournament-id (+ tournament-id u1))
    (ok tournament-id)
  )
)

(define-public (join-tournament (tournament-id uint))
  (let
    (
      (tournament (unwrap! (map-get? tournaments tournament-id) err-tournament-not-found))
      (current-block stacks-block-height)
      (existing-entry (map-get? tournament-participants { tournament-id: tournament-id, participant: tx-sender }))
    )
    (asserts! (is-none existing-entry) err-already-joined)
    (asserts! (is-eq (get state tournament) "created") err-invalid-tournament-state)
    (asserts! (< (get current-participants tournament) (get max-participants tournament)) err-tournament-full)
    
    (map-set tournament-participants 
      { tournament-id: tournament-id, participant: tx-sender }
      {
        joined-at: current-block,
        current-round: u1,
        total-wins: u0,
        eliminated: false
      }
    )
    
    (map-set tournaments tournament-id 
      (merge tournament { current-participants: (+ (get current-participants tournament) u1) })
    )
    
    (ok true)
  )
)

(define-public (start-tournament (tournament-id uint))
  (let
    (
      (tournament (unwrap! (map-get? tournaments tournament-id) err-tournament-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get creator tournament) tx-sender) err-not-authorized)
    (asserts! (is-eq (get state tournament) "created") err-invalid-tournament-state)
    (asserts! (>= (get current-participants tournament) u2) err-invalid-tournament-state)
    
    (map-set tournaments tournament-id 
      (merge tournament { 
        state: "active",
        started-at: (some current-block)
      })
    )
    
    (ok true)
  )
)

(define-public (advance-tournament (tournament-id uint))
  (let
    (
      (tournament (unwrap! (map-get? tournaments tournament-id) err-tournament-not-found))
      (current-round (get current-round tournament))
      (total-rounds (get total-rounds tournament))
    )
    (asserts! (is-eq (get creator tournament) tx-sender) err-not-authorized)
    (asserts! (is-eq (get state tournament) "active") err-invalid-tournament-state)
    (asserts! (< current-round total-rounds) err-invalid-round)
    
    (if (is-eq current-round total-rounds)
      (begin
        (try! (end-tournament tournament-id))
        (ok true)
      )
      (begin
        (map-set tournaments tournament-id 
          (merge tournament { current-round: (+ current-round u1) })
        )
        (ok true)
      )
    )
  )
)

(define-public (end-tournament (tournament-id uint))
  (let
    (
      (tournament (unwrap! (map-get? tournaments tournament-id) err-tournament-not-found))
      (current-block stacks-block-height)
      (champion (get-tournament-champion tournament-id))
    )
    (asserts! (is-eq (get creator tournament) tx-sender) err-not-authorized)
    (asserts! (is-eq (get state tournament) "active") err-invalid-tournament-state)
    
    (map-set tournaments tournament-id 
      (merge tournament { 
        state: "ended",
        ended-at: (some current-block),
        champion: champion
      })
    )
    
    (ok champion)
  )
)

(define-private (calculate-tournament-rounds (participants uint) (format (string-ascii 15)))
  (if (is-eq format "elimination")
    (if (<= participants u2) u1
      (if (<= participants u4) u2
        (if (<= participants u8) u3
          (if (<= participants u16) u4
            u5))))
    u1)
)

(define-public (set-tournament-bracket (tournament-id uint) (round uint) (bracket (list 16 { player1: principal, player2: principal, winner: (optional principal), game-id: (optional uint) })))
  (let
    (
      (tournament (unwrap! (map-get? tournaments tournament-id) err-tournament-not-found))
    )
    (asserts! (is-eq (get creator tournament) tx-sender) err-not-authorized)
    (asserts! (is-eq (get state tournament) "active") err-invalid-tournament-state)
    (asserts! (is-eq (get current-round tournament) round) err-invalid-round)
    
    (map-set tournament-brackets 
      { tournament-id: tournament-id, round: round }
      bracket
    )
    
    (ok true)
  )
)

(define-public (update-bracket-winner (tournament-id uint) (round uint) (player1 principal) (player2 principal) (winner principal))
  (let
    (
      (tournament (unwrap! (map-get? tournaments tournament-id) err-tournament-not-found))
      (bracket (default-to (list) (map-get? tournament-brackets { tournament-id: tournament-id, round: round })))
      (new-match { player1: player1, player2: player2, winner: (some winner), game-id: none })
      (updated-bracket (unwrap! (as-max-len? (append bracket new-match) u16) err-invalid-tournament-state))
    )
    (asserts! (is-eq (get creator tournament) tx-sender) err-not-authorized)
    (asserts! (is-eq (get state tournament) "active") err-invalid-tournament-state)
    (asserts! (or (is-eq player1 winner) (is-eq player2 winner)) err-not-authorized)
    
    (map-set tournament-brackets 
      { tournament-id: tournament-id, round: round }
      updated-bracket
    )
    
    (ok true)
  )
)

;; (define-private (get-round-winners (tournament-id uint) (round uint))
;;   (let
;;     (
;;       (bracket (default-to (list) (map-get? tournament-brackets { tournament-id: tournament-id, round: round })))
;;     )
;;     (fold extract-winner (unwrap! (as-max-len? (list) u16) (list)) bracket)
;;   )
;; )

;; (define-private (extract-winner (acc (list 16 principal)) (match-info { player1: principal, player2: principal, winner: (optional principal), game-id: (optional uint) }))
;;   (match (get winner match-info)
;;     winner-principal (unwrap! (as-max-len? (append acc winner-principal) u16) acc)
;;     acc
;;   )
;; )

(define-private (get-tournament-champion (tournament-id uint))
  (let
    (
      (tournament (unwrap! (map-get? tournaments tournament-id) none))
      (final-round (get total-rounds tournament))
      (final-bracket (default-to (list) (map-get? tournament-brackets { tournament-id: tournament-id, round: final-round })))
    )
    (if (> (len final-bracket) u0)
      (get winner (unwrap! (element-at final-bracket u0) none))
      none)
  )
)

(define-read-only (get-tournament (tournament-id uint))
  (map-get? tournaments tournament-id)
)

(define-read-only (get-tournament-bracket (tournament-id uint) (round uint))
  (map-get? tournament-brackets { tournament-id: tournament-id, round: round })
)

(define-read-only (get-tournament-participant (tournament-id uint) (participant principal))
  (map-get? tournament-participants { tournament-id: tournament-id, participant: participant })
)

(define-read-only (get-tournament-stats (tournament-id uint))
  (let
    (
      (tournament (unwrap! (map-get? tournaments tournament-id) err-tournament-not-found))
      (current-round (get current-round tournament))
      (total-rounds (get total-rounds tournament))
      (progress-percentage (/ (* current-round u100) total-rounds))
    )
    (ok {
      tournament-info: tournament,
      progress-percentage: progress-percentage,
      current-bracket: (map-get? tournament-brackets { tournament-id: tournament-id, round: current-round })
    })
  )
)

(define-public (join-as-spectator (game-id uint))
  (let
    (
      (game (unwrap! (map-get? games game-id) err-not-found))
      (current-block stacks-block-height)
      (existing-spectator (map-get? game-spectators { game-id: game-id, spectator: tx-sender }))
      (current-spectator-count (default-to u0 (map-get? game-spectator-count game-id)))
    )
    (asserts! (is-none existing-spectator) err-already-spectating)
    (asserts! (not (is-eq (get state game) "ended")) err-invalid-game-state)
    
    (map-set game-spectators
      { game-id: game-id, spectator: tx-sender }
      {
        joined-at: current-block,
        last-active: current-block
      }
    )
    
    (map-set game-spectator-count game-id (+ current-spectator-count u1))
    (ok true)
  )
)

(define-public (leave-as-spectator (game-id uint))
  (let
    (
      (game (unwrap! (map-get? games game-id) err-not-found))
      (existing-spectator (unwrap! (map-get? game-spectators { game-id: game-id, spectator: tx-sender }) err-not-spectating))
      (current-spectator-count (default-to u0 (map-get? game-spectator-count game-id)))
    )
    (map-delete game-spectators { game-id: game-id, spectator: tx-sender })
    (map-set game-spectator-count game-id (- current-spectator-count u1))
    (ok true)
  )
)

(define-public (update-spectator-activity (game-id uint))
  (let
    (
      (game (unwrap! (map-get? games game-id) err-not-found))
      (spectator-entry (unwrap! (map-get? game-spectators { game-id: game-id, spectator: tx-sender }) err-not-spectating))
      (current-block stacks-block-height)
    )
    (asserts! (not (is-eq (get state game) "ended")) err-invalid-game-state)
    
    (map-set game-spectators
      { game-id: game-id, spectator: tx-sender }
      (merge spectator-entry { last-active: current-block })
    )
    
    (ok true)
  )
)

(define-read-only (get-game-spectator-count (game-id uint))
  (default-to u0 (map-get? game-spectator-count game-id))
)

(define-read-only (get-spectator-info (game-id uint) (spectator principal))
  (map-get? game-spectators { game-id: game-id, spectator: spectator })
)

(define-read-only (is-spectating (game-id uint) (spectator principal))
  (is-some (map-get? game-spectators { game-id: game-id, spectator: spectator }))
)

(define-public (create-achievement (name (string-ascii 50)) (description (string-ascii 100)) (category (string-ascii 20)) (requirement-type (string-ascii 20)) (requirement-value uint) (points uint))
  (let
    (
      (achievement-id (var-get next-achievement-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> (len name) u0) err-invalid-game-state)
    (asserts! (> points u0) err-invalid-game-state)
    
    (map-set achievements achievement-id {
      name: name,
      description: description,
      category: category,
      requirement-type: requirement-type,
      requirement-value: requirement-value,
      points: points,
      is-active: true
    })
    
    (var-set next-achievement-id (+ achievement-id u1))
    (ok achievement-id)
  )
)

(define-public (unlock-achievement (player principal) (achievement-id uint))
  (let
    (
      (achievement (unwrap! (map-get? achievements achievement-id) err-achievement-not-found))
      (existing-unlock (map-get? player-achievements { player: player, achievement-id: achievement-id }))
      (player-stats (default-to { total-points: u0, total-unlocked: u0, games-won: u0, games-played: u0, highest-score: u0, total-score: u0 } (map-get? player-achievement-stats player)))
      (current-block stacks-block-height)
    )
    (asserts! (get is-active achievement) err-achievement-not-found)
    (asserts! (is-none existing-unlock) err-achievement-already-unlocked)
    
    (map-set player-achievements 
      { player: player, achievement-id: achievement-id }
      {
        unlocked-at: current-block,
        progress: (get requirement-value achievement)
      }
    )
    
    (map-set player-achievement-stats player
      (merge player-stats {
        total-points: (+ (get total-points player-stats) (get points achievement)),
        total-unlocked: (+ (get total-unlocked player-stats) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (update-player-stats (player principal) (games-won uint) (games-played uint) (score uint))
  (let
    (
      (current-stats (default-to { total-points: u0, total-unlocked: u0, games-won: u0, games-played: u0, highest-score: u0, total-score: u0 } (map-get? player-achievement-stats player)))
      (new-highest-score (if (> score (get highest-score current-stats)) score (get highest-score current-stats)))
    )
    (map-set player-achievement-stats player
      (merge current-stats {
        games-won: (+ (get games-won current-stats) games-won),
        games-played: (+ (get games-played current-stats) games-played),
        highest-score: new-highest-score,
        total-score: (+ (get total-score current-stats) score)
      })
    )
    
    (try! (check-and-unlock-achievements player))
    (ok true)
  )
)

(define-private (check-and-unlock-achievements (player principal))
  (let
    (
      (player-stats (default-to { total-points: u0, total-unlocked: u0, games-won: u0, games-played: u0, highest-score: u0, total-score: u0 } (map-get? player-achievement-stats player)))
    )
    (try! (check-achievement-unlock player u1 "games-won" (get games-won player-stats)))
    (try! (check-achievement-unlock player u2 "games-played" (get games-played player-stats)))
    (try! (check-achievement-unlock player u3 "highest-score" (get highest-score player-stats)))
    (try! (check-achievement-unlock player u4 "total-score" (get total-score player-stats)))
    (ok true)
  )
)

(define-private (check-achievement-unlock (player principal) (achievement-id uint) (requirement-type (string-ascii 20)) (current-value uint))
  (let
    (
      (achievement (map-get? achievements achievement-id))
      (existing-unlock (map-get? player-achievements { player: player, achievement-id: achievement-id }))
    )
    (match achievement
      ach (if (and 
                (is-none existing-unlock)
                (get is-active ach)
                (is-eq (get requirement-type ach) requirement-type)
                (>= current-value (get requirement-value ach)))
              (begin
                (try! (unlock-achievement player achievement-id))
                (ok true))
              (ok false))
      (ok false))
  )
)

(define-public (initialize-default-achievements)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (try! (create-achievement "First Victory" "Win your first game" "milestone" "games-won" u1 u100))
    (try! (create-achievement "Gaming Veteran" "Win 10 games" "milestone" "games-won" u10 u500))
    (try! (create-achievement "Champion" "Win 50 games" "milestone" "games-won" u50 u2000))
    (try! (create-achievement "Rookie Player" "Play 5 games" "participation" "games-played" u5 u50))
    (try! (create-achievement "Active Gamer" "Play 25 games" "participation" "games-played" u25 u200))
    (try! (create-achievement "Gaming Enthusiast" "Play 100 games" "participation" "games-played" u100 u800))
    (try! (create-achievement "High Scorer" "Achieve a score of 10000" "performance" "highest-score" u10000 u300))
    (try! (create-achievement "Score Master" "Achieve a score of 50000" "performance" "highest-score" u50000 u1000))
    (try! (create-achievement "Point Accumulator" "Accumulate 100000 total points" "performance" "total-score" u100000 u600))
    (try! (create-achievement "Point Legend" "Accumulate 1000000 total points" "performance" "total-score" u1000000 u3000))
    
    (ok true)
  )
)

(define-read-only (get-achievement (achievement-id uint))
  (map-get? achievements achievement-id)
)

(define-read-only (get-player-achievement (player principal) (achievement-id uint))
  (map-get? player-achievements { player: player, achievement-id: achievement-id })
)

(define-read-only (get-player-stats (player principal))
  (map-get? player-achievement-stats player)
)

(define-read-only (has-achievement (player principal) (achievement-id uint))
  (is-some (map-get? player-achievements { player: player, achievement-id: achievement-id }))
)

(define-read-only (get-total-achievements)
  (- (var-get next-achievement-id) u1)
)

(define-private (update-all-players-stats (game-id uint) (leaderboard (list 20 { player: principal, score: uint })) (winner (optional principal)))
  (let
    (
      (game (unwrap! (map-get? games game-id) err-not-found))
    )
    (try! (update-winner-stats winner))
    (try! (update-rating-for-game game-id winner leaderboard))
    (ok true)
  )
)

(define-private (update-rating-for-game (game-id uint) (winner (optional principal)) (leaderboard (list 20 { player: principal, score: uint })))
  (match winner
    w (if (>= (len leaderboard) u2)
        (let
          (
            (loser-entry (element-at leaderboard u1))
          )
          (match loser-entry
            loser (update-player-rating w (get player loser) game-id)
            (ok true)))
        (ok true))
    (ok true))
)

(define-private (update-winner-stats (winner (optional principal)))
  (match winner
    w (update-player-stats w u1 u1 u0)
    (ok true))
)

(define-public (initialize-skill-tiers)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set skill-tier-thresholds "Bronze" { min-rating: u0, max-rating: u1199, tier-index: u1 })
    (map-set skill-tier-thresholds "Silver" { min-rating: u1200, max-rating: u1599, tier-index: u2 })
    (map-set skill-tier-thresholds "Gold" { min-rating: u1600, max-rating: u1999, tier-index: u3 })
    (map-set skill-tier-thresholds "Platinum" { min-rating: u2000, max-rating: u2399, tier-index: u4 })
    (map-set skill-tier-thresholds "Diamond" { min-rating: u2400, max-rating: u2799, tier-index: u5 })
    (map-set skill-tier-thresholds "Master" { min-rating: u2800, max-rating: u3199, tier-index: u6 })
    (map-set skill-tier-thresholds "Grandmaster" { min-rating: u3200, max-rating: u999999, tier-index: u7 })
    
    (ok true)
  )
)

(define-public (initialize-player-rating (player principal))
  (let
    (
      (existing-rating (map-get? player-ratings player))
      (current-block stacks-block-height)
    )
    (asserts! (is-none existing-rating) err-already-exists)
    
    (map-set player-ratings player {
      current-rating: u1200,
      peak-rating: u1200,
      games-played: u0,
      wins: u0,
      losses: u0,
      win-streak: u0,
      longest-streak: u0,
      last-updated: current-block,
      skill-tier: "Silver"
    })
    
    (ok true)
  )
)

(define-public (update-player-rating (winner principal) (loser principal) (game-id uint))
  (let
    (
      (winner-rating (default-to { current-rating: u1200, peak-rating: u1200, games-played: u0, wins: u0, losses: u0, win-streak: u0, longest-streak: u0, last-updated: u0, skill-tier: "Silver" } (map-get? player-ratings winner)))
      (loser-rating (default-to { current-rating: u1200, peak-rating: u1200, games-played: u0, wins: u0, losses: u0, win-streak: u0, longest-streak: u0, last-updated: u0, skill-tier: "Silver" } (map-get? player-ratings loser)))
      (rating-change (calculate-elo-change (get current-rating winner-rating) (get current-rating loser-rating) true))
      (current-block stacks-block-height)
    )
    (unwrap! (update-winner-rating winner winner-rating rating-change current-block game-id (get current-rating loser-rating)) err-invalid-rating)
    (unwrap! (update-loser-rating loser loser-rating rating-change current-block game-id (get current-rating winner-rating)) err-invalid-rating)
    (ok true)
  )
)

(define-private (update-winner-rating (player principal) (current-stats { current-rating: uint, peak-rating: uint, games-played: uint, wins: uint, losses: uint, win-streak: uint, longest-streak: uint, last-updated: uint, skill-tier: (string-ascii 15) }) (rating-change uint) (current-block uint) (game-id uint) (opponent-rating uint))
  (let
    (
      (new-rating (+ (get current-rating current-stats) rating-change))
      (new-peak (if (> new-rating (get peak-rating current-stats)) new-rating (get peak-rating current-stats)))
      (new-streak (+ (get win-streak current-stats) u1))
      (new-longest (if (> new-streak (get longest-streak current-stats)) new-streak (get longest-streak current-stats)))
      (new-tier (get-skill-tier new-rating))
    )
    (map-set player-ratings player
      (merge current-stats {
        current-rating: new-rating,
        peak-rating: new-peak,
        games-played: (+ (get games-played current-stats) u1),
        wins: (+ (get wins current-stats) u1),
        win-streak: new-streak,
        longest-streak: new-longest,
        last-updated: current-block,
        skill-tier: new-tier
      })
    )
    
    (map-set rating-history { player: player, game-id: game-id } {
      rating-before: (get current-rating current-stats),
      rating-after: new-rating,
      rating-change: (to-int rating-change),
      opponent-rating: opponent-rating,
      result: "win"
    })
    
    (ok true)
  )
)

(define-private (update-loser-rating (player principal) (current-stats { current-rating: uint, peak-rating: uint, games-played: uint, wins: uint, losses: uint, win-streak: uint, longest-streak: uint, last-updated: uint, skill-tier: (string-ascii 15) }) (rating-change uint) (current-block uint) (game-id uint) (opponent-rating uint))
  (let
    (
      (new-rating (if (>= (get current-rating current-stats) rating-change) (- (get current-rating current-stats) rating-change) u0))
      (new-tier (get-skill-tier new-rating))
    )
    (map-set player-ratings player
      (merge current-stats {
        current-rating: new-rating,
        games-played: (+ (get games-played current-stats) u1),
        losses: (+ (get losses current-stats) u1),
        win-streak: u0,
        last-updated: current-block,
        skill-tier: new-tier
      })
    )
    
    (map-set rating-history { player: player, game-id: game-id } {
      rating-before: (get current-rating current-stats),
      rating-after: new-rating,
      rating-change: (- (to-int rating-change)),
      opponent-rating: opponent-rating,
      result: "loss"
    })
    
    (ok true)
  )
)

(define-private (calculate-elo-change (winner-rating uint) (loser-rating uint) (winner-won bool))
  (let
    (
      (rating-diff (if (>= winner-rating loser-rating) (- winner-rating loser-rating) (- loser-rating winner-rating)))
      (k-factor u32)
      (expected-score (if (>= winner-rating loser-rating)
                        (+ u500 (/ (* rating-diff u400) (+ rating-diff u400)))
                        (- u500 (/ (* rating-diff u400) (+ rating-diff u400)))))
      (actual-score (if winner-won u1000 u0))
      (change-raw (/ (* k-factor (if (>= actual-score expected-score) (- actual-score expected-score) (- expected-score actual-score))) u1000))
    )
    (if (< change-raw u5) u5 change-raw)
  )
)

(define-private (get-skill-tier (rating uint))
  (if (< rating u1200) "Bronze"
    (if (< rating u1600) "Silver"
      (if (< rating u2000) "Gold"
        (if (< rating u2400) "Platinum"
          (if (< rating u2800) "Diamond"
            (if (< rating u3200) "Master"
              "Grandmaster"))))))
)

(define-read-only (get-player-rating (player principal))
  (map-get? player-ratings player)
)

(define-read-only (get-rating-history (player principal) (game-id uint))
  (map-get? rating-history { player: player, game-id: game-id })
)

(define-read-only (get-skill-tier-info (tier-name (string-ascii 15)))
  (map-get? skill-tier-thresholds tier-name)
)

(define-read-only (calculate-win-rate (player principal))
  (match (map-get? player-ratings player)
    rating-data (let
                  (
                    (total-games (get games-played rating-data))
                    (wins (get wins rating-data))
                  )
                  (if (> total-games u0)
                    (some (/ (* wins u100) total-games))
                    none))
    none)
)

(define-read-only (get-rating-leaderboard (limit uint))
  (ok "Rating leaderboard functionality requires off-chain indexing")
)

(define-public (create-challenge (opponent principal) (game-name (string-ascii 50)) (max-players uint) (expiration-blocks uint))
  (let
    (
      (challenge-id (var-get next-challenge-id))
      (current-block stacks-block-height)
      (expires-at (+ current-block expiration-blocks))
      (challenger-challenges (default-to (list) (map-get? player-active-challenges tx-sender)))
      (opponent-challenges (default-to (list) (map-get? player-active-challenges opponent)))
      (challenger-history (default-to { total-sent: u0, total-received: u0, total-accepted: u0, total-declined: u0, total-expired: u0 } (map-get? player-challenge-history tx-sender)))
    )
    (asserts! (not (is-eq tx-sender opponent)) err-cannot-challenge-self)
    (asserts! (> expiration-blocks u0) err-invalid-expiration)
    (asserts! (> (len game-name) u0) err-invalid-game-state)
    (asserts! (>= max-players u2) err-invalid-game-state)
    
    (map-set player-challenges challenge-id {
      challenger: tx-sender,
      opponent: opponent,
      game-name: game-name,
      max-players: max-players,
      created-at: current-block,
      expires-at: expires-at,
      status: "pending",
      created-game-id: none,
      responded-at: none
    })
    
    (map-set player-active-challenges tx-sender
      (unwrap! (as-max-len? (append challenger-challenges challenge-id) u10) err-invalid-game-state)
    )
    
    (map-set player-active-challenges opponent
      (unwrap! (as-max-len? (append opponent-challenges challenge-id) u10) err-invalid-game-state)
    )
    
    (map-set player-challenge-history tx-sender
      (merge challenger-history { total-sent: (+ (get total-sent challenger-history) u1) })
    )
    
    (var-set next-challenge-id (+ challenge-id u1))
    (ok challenge-id)
  )
)

(define-public (accept-challenge (challenge-id uint))
  (let
    (
      (challenge (unwrap! (map-get? player-challenges challenge-id) err-challenge-not-found))
      (current-block stacks-block-height)
      (opponent-history (default-to { total-sent: u0, total-received: u0, total-accepted: u0, total-declined: u0, total-expired: u0 } (map-get? player-challenge-history tx-sender)))
      (game-id (var-get next-game-id))
    )
    (asserts! (is-eq (get opponent challenge) tx-sender) err-not-authorized)
    (asserts! (is-eq (get status challenge) "pending") err-challenge-already-responded)
    (asserts! (<= current-block (get expires-at challenge)) err-challenge-expired)
    
    (try! (create-game (get game-name challenge) (get max-players challenge)))
    
    (try! (join-game game-id))
    
    (map-set player-challenges challenge-id
      (merge challenge {
        status: "accepted",
        responded-at: (some current-block),
        created-game-id: (some game-id)
      })
    )
    
    (map-set player-challenge-history tx-sender
      (merge opponent-history {
        total-received: (+ (get total-received opponent-history) u1),
        total-accepted: (+ (get total-accepted opponent-history) u1)
      })
    )
    
    (ok game-id)
  )
)

(define-public (decline-challenge (challenge-id uint))
  (let
    (
      (challenge (unwrap! (map-get? player-challenges challenge-id) err-challenge-not-found))
      (current-block stacks-block-height)
      (opponent-history (default-to { total-sent: u0, total-received: u0, total-accepted: u0, total-declined: u0, total-expired: u0 } (map-get? player-challenge-history tx-sender)))
    )
    (asserts! (is-eq (get opponent challenge) tx-sender) err-not-authorized)
    (asserts! (is-eq (get status challenge) "pending") err-challenge-already-responded)
    
    (map-set player-challenges challenge-id
      (merge challenge {
        status: "declined",
        responded-at: (some current-block)
      })
    )
    
    (map-set player-challenge-history tx-sender
      (merge opponent-history {
        total-received: (+ (get total-received opponent-history) u1),
        total-declined: (+ (get total-declined opponent-history) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (cancel-challenge (challenge-id uint))
  (let
    (
      (challenge (unwrap! (map-get? player-challenges challenge-id) err-challenge-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get challenger challenge) tx-sender) err-not-authorized)
    (asserts! (is-eq (get status challenge) "pending") err-challenge-already-responded)
    
    (map-set player-challenges challenge-id
      (merge challenge {
        status: "cancelled",
        responded-at: (some current-block)
      })
    )
    
    (ok true)
  )
)

(define-public (mark-challenge-expired (challenge-id uint))
  (let
    (
      (challenge (unwrap! (map-get? player-challenges challenge-id) err-challenge-not-found))
      (current-block stacks-block-height)
      (opponent-history (default-to { total-sent: u0, total-received: u0, total-accepted: u0, total-declined: u0, total-expired: u0 } (map-get? player-challenge-history (get opponent challenge))))
    )
    (asserts! (is-eq (get status challenge) "pending") err-challenge-already-responded)
    (asserts! (> current-block (get expires-at challenge)) err-invalid-game-state)
    
    (map-set player-challenges challenge-id
      (merge challenge {
        status: "expired",
        responded-at: (some current-block)
      })
    )
    
    (map-set player-challenge-history (get opponent challenge)
      (merge opponent-history {
        total-expired: (+ (get total-expired opponent-history) u1)
      })
    )
    
    (ok true)
  )
)

(define-read-only (get-challenge (challenge-id uint))
  (map-get? player-challenges challenge-id)
)

(define-read-only (get-player-active-challenges (player principal))
  (map-get? player-active-challenges player)
)

(define-read-only (get-player-challenge-history (player principal))
  (map-get? player-challenge-history player)
)

(define-read-only (is-challenge-expired (challenge-id uint))
  (match (map-get? player-challenges challenge-id)
    challenge (> stacks-block-height (get expires-at challenge))
    false)
)

(define-read-only (get-challenge-time-remaining (challenge-id uint))
  (match (map-get? player-challenges challenge-id)
    challenge (if (> stacks-block-height (get expires-at challenge))
                (some u0)
                (some (- (get expires-at challenge) stacks-block-height)))
    none)
)
