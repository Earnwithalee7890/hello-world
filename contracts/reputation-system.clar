;; Reputation System - Clarity 4
;; On-chain reputation scoring for builders

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-invalid-score (err u301))
(define-constant err-unauthorized (err u302))

;; Data Variables
(define-data-var decay-rate uint u5) ;; 5% per period
(define-data-var min-reputation uint u0)
(define-data-var max-reputation uint u10000)

;; Data Maps
(define-map reputation-scores principal uint)
(define-map reputation-history {builder: principal, period: uint} uint)
(define-map activity-multipliers (string-ascii 20) uint)
(define-map authorized-updaters principal bool)

;; Read-Only Functions
(define-read-only (get-reputation (builder principal))
    (default-to u0 (map-get? reputation-scores builder))
)

(define-read-only (get-reputation-at-period (builder principal) (period uint))
    (map-get? reputation-history {builder: builder, period: period})
)

(define-read-only (get-activity-multiplier (activity (string-ascii 20)))
    (default-to u100 (map-get? activity-multipliers activity))
)

(define-read-only (is-authorized-updater (updater principal))
    (default-to false (map-get? authorized-updaters updater))
)

;; Public Functions
(define-public (add-reputation (builder principal) (activity (string-ascii 20)) (base-points uint))
    (let (
        (current-rep (get-reputation builder))
        (multiplier (get-activity-multiplier activity))
        (points (/ (* base-points multiplier) u100))
        (new-rep (+ current-rep points))
        (capped-rep (if (> new-rep (var-get max-reputation)) 
            (var-get max-reputation) 
            new-rep))
    )
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (is-authorized-updater tx-sender)
        ) err-unauthorized)
        
        (map-set reputation-scores builder capped-rep)
        (ok capped-rep)
    )
)

(define-public (subtract-reputation (builder principal) (points uint))
    (let (
        (current-rep (get-reputation builder))
        (new-rep (if (> points current-rep) u0 (- current-rep points)))
    )
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (is-authorized-updater tx-sender)
        ) err-unauthorized)
        
        (map-set reputation-scores builder new-rep)
        (ok new-rep)
    )
)

(define-public (apply-decay (builder principal))
    (let (
        (current-rep (get-reputation builder))
        (decay-amount (/ (* current-rep (var-get decay-rate)) u100))
        (new-rep (- current-rep decay-amount))
    )
        (map-set reputation-scores builder new-rep)
        (ok new-rep)
    )
)

(define-public (set-activity-multiplier (activity (string-ascii 20)) (multiplier uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set activity-multipliers activity multiplier))
    )
)

(define-public (authorize-updater (updater principal) (authorized bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-updaters updater authorized))
    )
)

(define-public (snapshot-reputation (builder principal) (period uint))
    (let (
        (current-rep (get-reputation builder))
    )
        (ok (map-set reputation-history {builder: builder, period: period} current-rep))
    )
)

;; Initialize default activity multipliers
(begin
    (map-set activity-multipliers "code-commit" u100)
    (map-set activity-multipliers "pr-review" u150)
    (map-set activity-multipliers "bug-fix" u200)
    (map-set activity-multipliers "feature" u300)
    (map-set activity-multipliers "documentation" u50)
)
