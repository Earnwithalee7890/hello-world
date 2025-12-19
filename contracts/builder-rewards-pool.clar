;; Builder Rewards Pool - Clarity 4
;; Manages reward distribution to builders with configurable tiers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-already-claimed (err u103))

;; Data Variables
(define-data-var pool-balance uint u0)
(define-data-var base-reward uint u1000000) ;; 1 STX in microstacks
(define-data-var tier-multiplier-bronze uint u100) ;; 1x
(define-data-var tier-multiplier-silver uint u150) ;; 1.5x
(define-data-var tier-multiplier-gold uint u200) ;; 2x
(define-data-var total-distributed uint u0)

;; Data Maps
(define-map builder-claims principal uint)
(define-map builder-tiers principal (string-ascii 10))
(define-map daily-claims {builder: principal, day: uint} bool)

;; Read-Only Functions
(define-read-only (get-pool-balance)
    (var-get pool-balance)
)

(define-read-only (get-builder-tier (builder principal))
    (default-to "bronze" (map-get? builder-tiers builder))
)

(define-read-only (get-builder-total-claims (builder principal))
    (default-to u0 (map-get? builder-claims builder))
)

(define-read-only (has-claimed-today (builder principal) (day uint))
    (default-to false (map-get? daily-claims {builder: builder, day: day}))
)

(define-read-only (calculate-reward (builder principal))
    (let (
        (tier (get-builder-tier builder))
        (base (var-get base-reward))
    )
        (if (is-eq tier "gold")
            (/ (* base (var-get tier-multiplier-gold)) u100)
            (if (is-eq tier "silver")
                (/ (* base (var-get tier-multiplier-silver)) u100)
                (/ (* base (var-get tier-multiplier-bronze)) u100)
            )
        )
    )
)

;; Public Functions
(define-public (deposit-to-pool (amount uint))
    (begin
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set pool-balance (+ (var-get pool-balance) amount))
        (ok true)
    )
)

(define-public (claim-reward (day uint))
    (let (
        (builder tx-sender)
        (reward (calculate-reward builder))
        (current-pool (var-get pool-balance))
    )
        (asserts! (>= current-pool reward) err-insufficient-balance)
        (asserts! (not (has-claimed-today builder day)) err-already-claimed)
        
        ;; Mark as claimed
        (map-set daily-claims {builder: builder, day: day} true)
        
        ;; Update totals
        (map-set builder-claims builder (+ (get-builder-total-claims builder) reward))
        (var-set pool-balance (- current-pool reward))
        (var-set total-distributed (+ (var-get total-distributed) reward))
        
        ;; Transfer reward
        (try! (as-contract (stx-transfer? reward tx-sender builder)))
        (ok reward)
    )
)

(define-public (set-builder-tier (builder principal) (tier (string-ascii 10)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set builder-tiers builder tier))
    )
)

(define-public (update-base-reward (new-reward uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-reward u0) err-invalid-amount)
        (ok (var-set base-reward new-reward))
    )
)

(define-public (update-tier-multipliers (bronze uint) (silver uint) (gold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set tier-multiplier-bronze bronze)
        (var-set tier-multiplier-silver silver)
        (var-set tier-multiplier-gold gold)
        (ok true)
    )
)

;; Initialize
(begin
    (map-set builder-tiers contract-owner "gold")
)
