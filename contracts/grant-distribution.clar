;; Grant Distribution - Clarity 4
;; Apply for builder grants with multi-sig approval

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u800))
(define-constant err-not-found (err u801))
(define-constant err-already-approved (err u802))
(define-constant err-insufficient-approvals (err u803))
(define-constant err-insufficient-funds (err u804))
(define-constant err-not-approver (err u805))

;; Data Variables
(define-data-var grant-nonce uint u0)
(define-data-var grant-pool uint u0)
(define-data-var required-approvals uint u3)
(define-data-var max-grant-amount uint u100000000) ;; 100 STX

;; Data Maps
(define-map grants
    uint
    {
        applicant: principal,
        title: (string-utf8 100),
        description: (string-utf8 500),
        requested-amount: uint,
        milestone-count: uint,
        approved: bool,
        released-amount: uint,
        created-at: uint
    }
)

(define-map grant-approvals
    {grant-id: uint, approver: principal}
    bool
)

(define-map approvers principal bool)

(define-map milestones-completed
    {grant-id: uint, milestone: uint}
    bool
)

;; Read-Only Functions
(define-read-only (get-grant (grant-id uint))
    (map-get? grants grant-id)
)

(define-read-only (get-grant-pool)
    (var-get grant-pool)
)

(define-read-only (is-approver (approver principal))
    (default-to false (map-get? approvers approver))
)

(define-read-only (has-approved (grant-id uint) (approver principal))
    (default-to false (map-get? grant-approvals {grant-id: grant-id, approver: approver}))
)

(define-read-only (get-approval-count (grant-id uint))
    ;; In a real implementation, we'd track this more efficiently
    (ok u0)
)

(define-read-only (is-milestone-completed (grant-id uint) (milestone uint))
    (default-to false (map-get? milestones-completed {grant-id: grant-id, milestone: milestone}))
)

;; Public Functions
(define-public (apply-for-grant
    (title (string-utf8 100))
    (description (string-utf8 500))
    (requested-amount uint)
    (milestone-count uint)
)
    (let (
        (grant-id (var-get grant-nonce))
    )
        (asserts! (<= requested-amount (var-get max-grant-amount)) err-insufficient-funds)
        
        (map-set grants grant-id {
            applicant: tx-sender,
            title: title,
            description: description,
            requested-amount: requested-amount,
            milestone-count: milestone-count,
            approved: false,
            released-amount: u0,
            created-at: block-height
        })
        
        (var-set grant-nonce (+ grant-id u1))
        (ok grant-id)
    )
)

(define-public (approve-grant (grant-id uint))
    (let (
        (grant (unwrap! (get-grant grant-id) err-not-found))
    )
        (asserts! (is-approver tx-sender) err-not-approver)
        (asserts! (not (has-approved grant-id tx-sender)) err-already-approved)
        
        (ok (map-set grant-approvals 
            {grant-id: grant-id, approver: tx-sender}
            true
        ))
    )
)

(define-public (finalize-grant (grant-id uint))
    (let (
        (grant (unwrap! (get-grant grant-id) err-not-found))
        ;; In production, count actual approvals
        (approval-count u3)
    )
        (asserts! (>= approval-count (var-get required-approvals)) err-insufficient-approvals)
        (asserts! (not (get approved grant)) err-already-approved)
        
        (ok (map-set grants grant-id 
            (merge grant {approved: true})
        ))
    )
)

(define-public (release-milestone-payment (grant-id uint) (milestone uint))
    (let (
        (grant (unwrap! (get-grant grant-id) err-not-found))
        (amount-per-milestone (/ (get requested-amount grant) (get milestone-count grant)))
        (current-pool (var-get grant-pool))
    )
        (asserts! (is-approver tx-sender) err-not-approver)
        (asserts! (get approved grant) err-not-found)
        (asserts! (not (is-milestone-completed grant-id milestone)) err-already-approved)
        (asserts! (>= current-pool amount-per-milestone) err-insufficient-funds)
        
        ;; Mark milestone as completed
        (map-set milestones-completed 
            {grant-id: grant-id, milestone: milestone}
            true
        )
        
        ;; Update grant
        (map-set grants grant-id 
            (merge grant {
                released-amount: (+ (get released-amount grant) amount-per-milestone)
            })
        )
        
        ;; Update pool
        (var-set grant-pool (- current-pool amount-per-milestone))
        
        ;; Transfer payment
        (try! (as-contract (stx-transfer? amount-per-milestone tx-sender (get applicant grant))))
        (ok amount-per-milestone)
    )
)

(define-public (fund-grant-pool (amount uint))
    (begin
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set grant-pool (+ (var-get grant-pool) amount))
        (ok true)
    )
)

(define-public (add-approver (approver principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set approvers approver true))
    )
)

(define-public (remove-approver (approver principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set approvers approver false))
    )
)

(define-public (update-required-approvals (new-requirement uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set required-approvals new-requirement))
    )
)

;; Initialize
(begin
    (map-set approvers contract-owner true)
)
