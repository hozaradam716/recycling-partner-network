;; Recycling Partner Network Smart Contract
;; A blockchain platform for registering and rewarding verified recyclers and collection agents

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-partner-suspended (err u105))
(define-constant err-partner-banned (err u106))
(define-constant err-invalid-status (err u107))
(define-constant err-insufficient-balance (err u108))
(define-constant err-invalid-material-type (err u109))
(define-constant err-invalid-verification-level (err u110))

;; Base reward rate per kilogram (in micro-STX)
(define-constant base-reward-rate u1000)

;; Partner status constants
(define-constant status-active "active")
(define-constant status-suspended "suspended")
(define-constant status-banned "banned")

;; Verification levels
(define-constant verification-unverified "unverified")
(define-constant verification-basic "basic")
(define-constant verification-advanced "advanced")
(define-constant verification-premium "premium")

;; Partner types
(define-constant partner-type-recycler "recycler")
(define-constant partner-type-agent "collection-agent")

;; Material types
(define-constant material-plastic "plastic")
(define-constant material-glass "glass")
(define-constant material-metal "metal")
(define-constant material-paper "paper")
(define-constant material-organic "organic")
(define-constant material-electronic "electronic")

;; Data Variables
(define-data-var partner-counter uint u0)
(define-data-var collection-counter uint u0)
(define-data-var total-materials-collected uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var active-partners-count uint u0)

;; Data Maps

;; Partner profile storage
(define-map partners
  { partner-id: uint }
  {
    owner: principal,
    partner-type: (string-ascii 20),
    name: (string-utf8 100),
    contact: (string-utf8 100),
    location: (string-utf8 200),
    verification-level: (string-ascii 20),
    status: (string-ascii 20),
    registered-at: uint,
    total-collections: uint,
    total-materials-kg: uint,
    total-rewards-earned: uint,
    accumulated-rewards: uint
  }
)

;; Map principal to partner-id
(define-map principal-to-partner
  { owner: principal }
  { partner-id: uint }
)

;; Collection records
(define-map collections
  { collection-id: uint }
  {
    partner-id: uint,
    material-type: (string-ascii 20),
    weight-kg: uint,
    collected-at: uint,
    reward-amount: uint,
    verified: bool
  }
)

;; Partner collection history tracking
(define-map partner-collection-list
  { partner-id: uint, index: uint }
  { collection-id: uint }
)

;; Material type statistics
(define-map material-stats
  { material-type: (string-ascii 20) }
  { total-weight: uint, collection-count: uint }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Validate material type
(define-private (is-valid-material-type (material (string-ascii 20)))
  (or
    (is-eq material material-plastic)
    (is-eq material material-glass)
    (is-eq material material-metal)
    (is-eq material material-paper)
    (is-eq material material-organic)
    (is-eq material material-electronic)
  )
)

;; Validate verification level
(define-private (is-valid-verification-level (level (string-ascii 20)))
  (or
    (is-eq level verification-unverified)
    (is-eq level verification-basic)
    (is-eq level verification-advanced)
    (is-eq level verification-premium)
  )
)

;; Get verification multiplier (returns percentage * 10 for precision)
(define-private (get-verification-multiplier (level (string-ascii 20)))
  (if (is-eq level verification-premium)
    u20
    (if (is-eq level verification-advanced)
      u15
      (if (is-eq level verification-basic)
        u12
        u10
      )
    )
  )
)

;; Calculate reward based on weight and verification level
(define-private (calculate-collection-reward (weight-kg uint) (verification-level (string-ascii 20)))
  (let
    (
      (base-reward (* weight-kg base-reward-rate))
      (multiplier (get-verification-multiplier verification-level))
    )
    (/ (* base-reward multiplier) u10)
  )
)

;; Update material statistics
(define-private (update-material-stats (material-type (string-ascii 20)) (weight uint))
  (let
    (
      (current-stats (default-to 
        { total-weight: u0, collection-count: u0 }
        (map-get? material-stats { material-type: material-type })
      ))
    )
    (map-set material-stats
      { material-type: material-type }
      {
        total-weight: (+ (get total-weight current-stats) weight),
        collection-count: (+ (get collection-count current-stats) u1)
      }
    )
  )
)

;; Public Functions

;; Register as a new partner
(define-public (register-partner 
  (partner-type (string-ascii 20))
  (name (string-utf8 100))
  (contact (string-utf8 100))
  (location (string-utf8 200))
)
  (let
    (
      (new-partner-id (+ (var-get partner-counter) u1))
      (caller tx-sender)
    )
    ;; Check if partner already registered
    (asserts! (is-none (map-get? principal-to-partner { owner: caller })) err-already-exists)
    
    ;; Validate partner type
    (asserts! 
      (or (is-eq partner-type partner-type-recycler) (is-eq partner-type partner-type-agent))
      err-invalid-input
    )
    
    ;; Create partner profile
    (map-set partners
      { partner-id: new-partner-id }
      {
        owner: caller,
        partner-type: partner-type,
        name: name,
        contact: contact,
        location: location,
        verification-level: verification-unverified,
        status: status-active,
        registered-at: stacks-block-height,
        total-collections: u0,
        total-materials-kg: u0,
        total-rewards-earned: u0,
        accumulated-rewards: u0
      }
    )
    
    ;; Map principal to partner ID
    (map-set principal-to-partner
      { owner: caller }
      { partner-id: new-partner-id }
    )
    
    ;; Update counters
    (var-set partner-counter new-partner-id)
    (var-set active-partners-count (+ (var-get active-partners-count) u1))
    
    (ok new-partner-id)
  )
)

;; Record a collection activity
(define-public (record-collection
  (partner-id uint)
  (material-type (string-ascii 20))
  (weight-kg uint)
)
  (let
    (
      (partner (unwrap! (map-get? partners { partner-id: partner-id }) err-not-found))
      (new-collection-id (+ (var-get collection-counter) u1))
      (reward (calculate-collection-reward weight-kg (get verification-level partner)))
    )
    ;; Verify caller is the partner owner
    (asserts! (is-eq tx-sender (get owner partner)) err-unauthorized)
    
    ;; Verify partner is active
    (asserts! (is-eq (get status partner) status-active) err-partner-suspended)
    
    ;; Validate material type
    (asserts! (is-valid-material-type material-type) err-invalid-material-type)
    
    ;; Validate weight
    (asserts! (> weight-kg u0) err-invalid-input)
    
    ;; Create collection record
    (map-set collections
      { collection-id: new-collection-id }
      {
        partner-id: partner-id,
        material-type: material-type,
        weight-kg: weight-kg,
        collected-at: stacks-block-height,
        reward-amount: reward,
        verified: true
      }
    )
    
    ;; Add to partner collection list
    (map-set partner-collection-list
      { partner-id: partner-id, index: (get total-collections partner) }
      { collection-id: new-collection-id }
    )
    
    ;; Update partner statistics
    (map-set partners
      { partner-id: partner-id }
      (merge partner {
        total-collections: (+ (get total-collections partner) u1),
        total-materials-kg: (+ (get total-materials-kg partner) weight-kg),
        total-rewards-earned: (+ (get total-rewards-earned partner) reward),
        accumulated-rewards: (+ (get accumulated-rewards partner) reward)
      })
    )
    
    ;; Update material statistics
    (update-material-stats material-type weight-kg)
    
    ;; Update global statistics
    (var-set collection-counter new-collection-id)
    (var-set total-materials-collected (+ (var-get total-materials-collected) weight-kg))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward))
    
    (ok { collection-id: new-collection-id, reward: reward })
  )
)

;; Claim accumulated rewards
(define-public (claim-rewards (partner-id uint))
  (let
    (
      (partner (unwrap! (map-get? partners { partner-id: partner-id }) err-not-found))
      (reward-amount (get accumulated-rewards partner))
    )
    ;; Verify caller is the partner owner
    (asserts! (is-eq tx-sender (get owner partner)) err-unauthorized)
    
    ;; Verify partner is active
    (asserts! (is-eq (get status partner) status-active) err-partner-suspended)
    
    ;; Verify there are rewards to claim
    (asserts! (> reward-amount u0) err-insufficient-balance)
    
    ;; Reset accumulated rewards
    (map-set partners
      { partner-id: partner-id }
      (merge partner { accumulated-rewards: u0 })
    )
    
    (ok reward-amount)
  )
)

;; Update partner information
(define-public (update-partner-info
  (partner-id uint)
  (new-contact (string-utf8 100))
  (new-location (string-utf8 200))
)
  (let
    (
      (partner (unwrap! (map-get? partners { partner-id: partner-id }) err-not-found))
    )
    ;; Verify caller is the partner owner
    (asserts! (is-eq tx-sender (get owner partner)) err-unauthorized)
    
    ;; Update partner info
    (map-set partners
      { partner-id: partner-id }
      (merge partner {
        contact: new-contact,
        location: new-location
      })
    )
    
    (ok true)
  )
)

;; Administrative Functions

;; Upgrade partner verification level
(define-public (upgrade-partner-verification
  (partner-id uint)
  (new-level (string-ascii 20))
)
  (let
    (
      (partner (unwrap! (map-get? partners { partner-id: partner-id }) err-not-found))
    )
    ;; Only contract owner can upgrade verification
    (asserts! (is-contract-owner) err-owner-only)
    
    ;; Validate verification level
    (asserts! (is-valid-verification-level new-level) err-invalid-verification-level)
    
    ;; Update verification level
    (map-set partners
      { partner-id: partner-id }
      (merge partner { verification-level: new-level })
    )
    
    (ok true)
  )
)

;; Suspend a partner
(define-public (suspend-partner (partner-id uint))
  (let
    (
      (partner (unwrap! (map-get? partners { partner-id: partner-id }) err-not-found))
    )
    ;; Only contract owner can suspend
    (asserts! (is-contract-owner) err-owner-only)
    
    ;; Verify partner is currently active
    (asserts! (is-eq (get status partner) status-active) err-invalid-status)
    
    ;; Update status to suspended
    (map-set partners
      { partner-id: partner-id }
      (merge partner { status: status-suspended })
    )
    
    ;; Update active partners count
    (var-set active-partners-count (- (var-get active-partners-count) u1))
    
    (ok true)
  )
)

;; Reactivate a suspended partner
(define-public (reactivate-partner (partner-id uint))
  (let
    (
      (partner (unwrap! (map-get? partners { partner-id: partner-id }) err-not-found))
    )
    ;; Only contract owner can reactivate
    (asserts! (is-contract-owner) err-owner-only)
    
    ;; Verify partner is suspended
    (asserts! (is-eq (get status partner) status-suspended) err-invalid-status)
    
    ;; Update status to active
    (map-set partners
      { partner-id: partner-id }
      (merge partner { status: status-active })
    )
    
    ;; Update active partners count
    (var-set active-partners-count (+ (var-get active-partners-count) u1))
    
    (ok true)
  )
)

;; Ban a partner permanently
(define-public (ban-partner (partner-id uint))
  (let
    (
      (partner (unwrap! (map-get? partners { partner-id: partner-id }) err-not-found))
      (was-active (is-eq (get status partner) status-active))
    )
    ;; Only contract owner can ban
    (asserts! (is-contract-owner) err-owner-only)
    
    ;; Verify partner is not already banned
    (asserts! (not (is-eq (get status partner) status-banned)) err-invalid-status)
    
    ;; Update status to banned
    (map-set partners
      { partner-id: partner-id }
      (merge partner { status: status-banned })
    )
    
    ;; Update active partners count if partner was active
    (if was-active
      (var-set active-partners-count (- (var-get active-partners-count) u1))
      true
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get partner details
(define-read-only (get-partner-details (partner-id uint))
  (map-get? partners { partner-id: partner-id })
)

;; Get partner ID from principal
(define-read-only (get-partner-id-by-principal (owner principal))
  (map-get? principal-to-partner { owner: owner })
)

;; Get collection record
(define-read-only (get-collection-record (collection-id uint))
  (map-get? collections { collection-id: collection-id })
)

;; Get specific partner collection
(define-read-only (get-partner-collection (partner-id uint) (index uint))
  (match (map-get? partner-collection-list { partner-id: partner-id, index: index })
    collection-ref (map-get? collections { collection-id: (get collection-id collection-ref) })
    none
  )
)

;; Get material statistics
(define-read-only (get-material-stats (material-type (string-ascii 20)))
  (map-get? material-stats { material-type: material-type })
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-partners: (var-get partner-counter),
    active-partners: (var-get active-partners-count),
    total-collections: (var-get collection-counter),
    total-materials-kg: (var-get total-materials-collected),
    total-rewards-distributed: (var-get total-rewards-distributed)
  })
)

;; Calculate potential reward for a collection
(define-read-only (calculate-reward (weight-kg uint) (verification-level (string-ascii 20)))
  (ok (calculate-collection-reward weight-kg verification-level))
)

;; Get partner count
(define-read-only (get-partner-count)
  (ok (var-get partner-counter))
)

;; Get collection count
(define-read-only (get-collection-count)
  (ok (var-get collection-counter))
)

;; Get active partners count
(define-read-only (get-active-partners-count)
  (ok (var-get active-partners-count))
)

;; Get total materials collected
(define-read-only (get-total-materials-collected)
  (ok (var-get total-materials-collected))
)

;; Get total rewards distributed
(define-read-only (get-total-rewards-distributed)
  (ok (var-get total-rewards-distributed))
)

;; title: recycling-partner-network
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

