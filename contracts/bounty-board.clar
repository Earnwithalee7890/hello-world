;; Bounty Board - Clarity 4
;; Post and claim bounties with escrow mechanism

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u400))
(define-constant err-not-found (err u401))
(define-constant err-already-claimed (err u402))
(define-constant err-unauthorized (err u403))
(define-constant err-insufficient-funds (err u404))
(define-constant err-already-approved (err u405))

;; Data Variables
(define-data-var bounty-nonce uint u0)
(define-data-var platform-fee-percent uint u5) ;; 5%

;; Data Maps
(define-map bounties
    uint
    {
        creator: principal,
        title: (string-utf8 100),
        description: (string-utf8 500),
        reward: uint,
        claimed-by: (optional principal),
        approved: bool,
        deadline: uint,
        created-at: uint
    }
)

(define-map bounty-submissions
    {bounty-id: uint, submitter: principal}
    {
        submission-url: (string-utf8 200),
        submitted-at: uint,
        approved: bool
    }
)

(define-map bounty-reviews
    {bounty-id: uint, reviewer: principal}
    bool
)

;; Read-Only Functions
(define-read-only (get-bounty (bounty-id uint))
    (map-get? bounties bounty-id)
)

(define-read-only (get-submission (bounty-id uint) (submitter principal))
    (map-get? bounty-submissions {bounty-id: bounty-id, submitter: submitter})
)

(define-read-only (get-bounty-count)
    (var-get bounty-nonce)
)

(define-read-only (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-percent)) u100)
)

;; Public Functions
(define-public (create-bounty
    (title (string-utf8 100))
    (description (string-utf8 500))
    (reward uint)
    (deadline uint)
)
    (let (
        (bounty-id (var-get bounty-nonce))
    )
        ;; Transfer reward to contract escrow
        (try! (stx-transfer? reward tx-sender (as-contract tx-sender)))
        
        (map-set bounties bounty-id {
            creator: tx-sender,
            title: title,
            description: description,
            reward: reward,
            claimed-by: none,
            approved: false,
            deadline: deadline,
            created-at: block-height
        })
        
        (var-set bounty-nonce (+ bounty-id u1))
        (ok bounty-id)
    )
)

(define-public (submit-bounty (bounty-id uint) (submission-url (string-utf8 200)))
    (let (
        (bounty (unwrap! (get-bounty bounty-id) err-not-found))
    )
        (asserts! (is-none (get claimed-by bounty)) err-already-claimed)
        
        (ok (map-set bounty-submissions 
            {bounty-id: bounty-id, submitter: tx-sender}
            {
                submission-url: submission-url,
                submitted-at: block-height,
                approved: false
            }
        ))
    )
)

(define-public (approve-submission (bounty-id uint) (submitter principal))
    (let (
        (bounty (unwrap! (get-bounty bounty-id) err-not-found))
        (submission (unwrap! (get-submission bounty-id submitter) err-not-found))
        (reward (get reward bounty))
        (platform-fee (calculate-platform-fee reward))
        (payout (- reward platform-fee))
    )
        (asserts! (is-eq tx-sender (get creator bounty)) err-unauthorized)
        (asserts! (not (get approved bounty)) err-already-approved)
        
        ;; Mark submission as approved
        (map-set bounty-submissions 
            {bounty-id: bounty-id, submitter: submitter}
            (merge submission {approved: true})
        )
        
        ;; Mark bounty as claimed
        (map-set bounties bounty-id 
            (merge bounty {
                claimed-by: (some submitter),
                approved: true
            })
        )
        
        ;; Transfer rewards
        (try! (as-contract (stx-transfer? payout tx-sender submitter)))
        (try! (as-contract (stx-transfer? platform-fee tx-sender contract-owner)))
        
        (ok true)
    )
)

(define-public (add-review (bounty-id uint))
    (let (
        (bounty (unwrap! (get-bounty bounty-id) err-not-found))
    )
        (ok (map-set bounty-reviews 
            {bounty-id: bounty-id, reviewer: tx-sender}
            true
        ))
    )
)

(define-public (cancel-bounty (bounty-id uint))
    (let (
        (bounty (unwrap! (get-bounty bounty-id) err-not-found))
        (reward (get reward bounty))
    )
        (asserts! (is-eq tx-sender (get creator bounty)) err-unauthorized)
        (asserts! (is-none (get claimed-by bounty)) err-already-claimed)
        
        ;; Refund creator
        (try! (as-contract (stx-transfer? reward tx-sender (get creator bounty))))
        
        ;; Mark as claimed to prevent further submissions
        (ok (map-set bounties bounty-id 
            (merge bounty {claimed-by: (some tx-sender)})
        ))
    )
)

(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set platform-fee-percent new-fee))
    )
)
