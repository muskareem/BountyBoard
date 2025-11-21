;; BountyBoard - A Task Bounty Smart Contract for Stacks
;; Allows users to post bounties for tasks and claim rewards upon completion

;; Constants
(define-constant contract-admin tx-sender)
(define-constant err-admin-only (err u200))
(define-constant err-bounty-missing (err u201))
(define-constant err-bounty-exists (err u202))
(define-constant err-time-expired (err u203))
(define-constant err-still-active (err u204))
(define-constant err-threshold-not-reached (err u205))
(define-constant err-threshold-reached (err u206))
(define-constant err-invalid-stake (err u207))
(define-constant err-no-stake-found (err u208))
(define-constant err-transaction-failed (err u209))
(define-constant err-invalid-input (err u210))

;; Data Variables
(define-data-var bounty-counter uint u0)

;; Data Maps
(define-map bounties
  uint
  {
    poster: principal,
    task-name: (string-ascii 100),
    task-details: (string-ascii 500),
    reward-amount: uint,
    expiration: uint,
    total-staked: uint,
    claimed: bool,
    available: bool
  }
)

(define-map stakes
  {bounty-id: uint, staker: principal}
  uint
)

(define-map poster-bounties
  principal
  (list 100 uint)
)

;; Read-Only Functions

(define-read-only (get-bounty (bounty-id uint))
  (map-get? bounties bounty-id)
)

(define-read-only (get-stake (bounty-id uint) (staker principal))
  (default-to u0 (map-get? stakes {bounty-id: bounty-id, staker: staker}))
)

(define-read-only (get-poster-bounties (poster principal))
  (default-to (list) (map-get? poster-bounties poster))
)

(define-read-only (get-bounty-counter)
  (var-get bounty-counter)
)

(define-read-only (has-bounty-expired (bounty-id uint))
  (match (map-get? bounties bounty-id)
    bounty (>= stacks-block-height (get expiration bounty))
    false
  )
)

(define-read-only (is-threshold-reached (bounty-id uint))
  (match (map-get? bounties bounty-id)
    bounty (>= (get total-staked bounty) (get reward-amount bounty))
    false
  )
)

;; Public Functions

(define-public (post-bounty (task-name (string-ascii 100)) (task-details (string-ascii 500)) (reward-amount uint) (time-limit uint))
  (let
    (
      (bounty-id (var-get bounty-counter))
      (expiration (+ stacks-block-height time-limit))
    )
    (asserts! (> reward-amount u0) err-invalid-input)
    (asserts! (> time-limit u0) err-invalid-input)
    
    (map-set bounties
      bounty-id
      {
        poster: tx-sender,
        task-name: task-name,
        task-details: task-details,
        reward-amount: reward-amount,
        expiration: expiration,
        total-staked: u0,
        claimed: false,
        available: true
      }
    )
    
    (map-set poster-bounties
      tx-sender
      (unwrap-panic (as-max-len? (append (get-poster-bounties tx-sender) bounty-id) u100))
    )
    
    (var-set bounty-counter (+ bounty-id u1))
    (ok bounty-id)
  )
)

(define-public (stake-on-bounty (bounty-id uint) (stake-amount uint))
  (let
    (
      (bounty (unwrap! (map-get? bounties bounty-id) err-bounty-missing))
      (existing-stake (get-stake bounty-id tx-sender))
    )
    (asserts! (get available bounty) err-bounty-missing)
    (asserts! (< stacks-block-height (get expiration bounty)) err-time-expired)
    (asserts! (> stake-amount u0) err-invalid-stake)
    
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    
    (map-set stakes
      {bounty-id: bounty-id, staker: tx-sender}
      (+ existing-stake stake-amount)
    )
    
    (map-set bounties
      bounty-id
      (merge bounty {total-staked: (+ (get total-staked bounty) stake-amount)})
    )
    
    (ok true)
  )
)

(define-public (claim-reward (bounty-id uint))
  (let
    (
      (bounty (unwrap! (map-get? bounties bounty-id) err-bounty-missing))
    )
    (asserts! (is-eq tx-sender (get poster bounty)) err-admin-only)
    (asserts! (get available bounty) err-bounty-missing)
    (asserts! (>= stacks-block-height (get expiration bounty)) err-still-active)
    (asserts! (>= (get total-staked bounty) (get reward-amount bounty)) err-threshold-not-reached)
    (asserts! (not (get claimed bounty)) err-threshold-reached)
    
    (try! (as-contract (stx-transfer? (get total-staked bounty) tx-sender (get poster bounty))))
    
    (map-set bounties
      bounty-id
      (merge bounty {claimed: true, available: false})
    )
    
    (ok true)
  )
)

(define-public (reclaim-stake (bounty-id uint))
  (let
    (
      (bounty (unwrap! (map-get? bounties bounty-id) err-bounty-missing))
      (my-stake (get-stake bounty-id tx-sender))
    )
    (asserts! (get available bounty) err-bounty-missing)
    (asserts! (>= stacks-block-height (get expiration bounty)) err-still-active)
    (asserts! (< (get total-staked bounty) (get reward-amount bounty)) err-threshold-reached)
    (asserts! (> my-stake u0) err-no-stake-found)
    
    (try! (as-contract (stx-transfer? my-stake tx-sender tx-sender)))
    
    (map-set stakes
      {bounty-id: bounty-id, staker: tx-sender}
      u0
    )
    
    (map-set bounties
      bounty-id
      (merge bounty {total-staked: (- (get total-staked bounty) my-stake)})
    )
    
    (ok true)
  )
)

(define-public (remove-bounty (bounty-id uint))
  (let
    (
      (bounty (unwrap! (map-get? bounties bounty-id) err-bounty-missing))
    )
    (asserts! (is-eq tx-sender (get poster bounty)) err-admin-only)
    (asserts! (get available bounty) err-bounty-missing)
    (asserts! (is-eq (get total-staked bounty) u0) err-invalid-input)
    
    (map-set bounties
      bounty-id
      (merge bounty {available: false})
    )
    
    (ok true)
  )
)