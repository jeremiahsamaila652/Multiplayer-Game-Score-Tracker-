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

(define-data-var next-game-id uint u1)
(define-data-var next-tournament-id uint u1)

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
