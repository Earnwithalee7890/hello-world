;; Contribution Tracker - Clarity 4
;; Log on-chain contributions with weighting

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u1200))
(define-constant err-unauthorized (err u1201))

(define-data-var contribution-nonce uint u0)

(define-map contributions
    uint
    {contributor: principal, category: (string-ascii 20), 
     weight: uint, description: (string-utf8 200), 
     timestamp: uint}
)

(define-map contributor-totals
    principal
    {total-contributions: uint, total-weight: uint}
)

(define-map category-weights (string-ascii 20) uint)
(define-map authorized-trackers principal bool)

(define-read-only (get-contribution (contribution-id uint))
    (map-get? contributions contribution-id))

(define-read-only (get-contributor-totals (contributor principal))
    (default-to {total-contributions: u0, total-weight: u0} 
        (map-get? contributor-totals contributor)))

(define-read-only (get-category-weight (category (string-ascii 20)))
    (default-to u100 (map-get? category-weights category)))

(define-public (log-contribution 
    (contributor principal)
    (category (string-ascii 20))
    (description (string-utf8 200))
)
    (let ((contribution-id (var-get contribution-nonce))
          (weight (get-category-weight category))
          (totals (get-contributor-totals contributor)))
        (asserts! (or (is-eq tx-sender contract-owner)
            (default-to false (map-get? authorized-trackers tx-sender)))
            err-unauthorized)
        (map-set contributions contribution-id {
            contributor: contributor, category: category,
            weight: weight, description: description,
            timestamp: block-height})
        (map-set contributor-totals contributor {
            total-contributions: (+ (get total-contributions totals) u1),
            total-weight: (+ (get total-weight totals) weight)})
        (var-set contribution-nonce (+ contribution-id u1))
        (ok contribution-id)))

(define-public (set-category-weight (category (string-ascii 20)) (weight uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set category-weights category weight))))

;; Initialize weights
(begin
    (map-set category-weights "code" u100)
    (map-set category-weights "docs" u50)
    (map-set category-weights "review" u75)
    (map-set category-weights "design" u80))
