;; Code Review Incentives - Clarity 4
;; Reward code reviewers with quality scoring

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u1000))
(define-constant err-not-found (err u1001))
(define-constant err-already-reviewed (err u1002))

(define-data-var review-nonce uint u0)
(define-data-var reward-pool uint u0)
(define-data-var base-review-reward uint u500000)

(define-map reviews
    uint
    {reviewer: principal, pr-url: (string-utf8 200), quality-score: uint, 
     rewarded: bool, created-at: uint}
)

(define-map reviewer-stats
    principal
    {total-reviews: uint, total-earned: uint, avg-quality: uint}
)

(define-read-only (get-review (review-id uint))
    (map-get? reviews review-id))

(define-read-only (get-reviewer-stats (reviewer principal))
    (default-to {total-reviews: u0, total-earned: u0, avg-quality: u0} 
        (map-get? reviewer-stats reviewer)))

(define-public (submit-review (pr-url (string-utf8 200)) (quality-score uint))
    (let ((review-id (var-get review-nonce)))
        (map-set reviews review-id {
            reviewer: tx-sender, pr-url: pr-url, quality-score: quality-score,
            rewarded: false, created-at: block-height})
        (var-set review-nonce (+ review-id u1))
        (ok review-id)))

(define-public (reward-review (review-id uint))
    (let ((review (unwrap! (get-review review-id) err-not-found))
          (reward (/ (* (var-get base-review-reward) (get quality-score review)) u100)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (try! (as-contract (stx-transfer? reward tx-sender (get reviewer review))))
        (ok true)))
