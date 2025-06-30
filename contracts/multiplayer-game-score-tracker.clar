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

(define-data-var next-game-id uint u1)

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
    )
    (ok {
      game-info: game,
      highest-score: highest-score,
      total-submissions: total-submissions,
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
