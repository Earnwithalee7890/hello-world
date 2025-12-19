;; Builder DAO - Clarity 4
;; Governance with proposal creation and voting

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u700))
(define-constant err-not-found (err u701))
(define-constant err-already-voted (err u702))
(define-constant err-proposal-ended (err u703))
(define-constant err-proposal-active (err u704))
(define-constant err-insufficient-votes (err u705))

;; Data Variables
(define-data-var proposal-nonce uint u0)
(define-data-var voting-period uint u1440) ;; ~10 days in blocks
(define-data-var quorum-threshold uint u100) ;; Minimum votes needed

;; Data Maps
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-utf8 100),
        description: (string-utf8 500),
        start-height: uint,
        end-height: uint,
        yes-votes: uint,
        no-votes: uint,
        executed: bool
    }
)

(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, weight: uint}
)

(define-map voting-power principal uint)

;; Read-Only Functions
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (get-voting-power (voter principal))
    (default-to u0 (map-get? voting-power voter))
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (get-vote proposal-id voter))
)

(define-read-only (is-proposal-active (proposal-id uint))
    (match (get-proposal proposal-id)
        proposal (and 
            (>= block-height (get start-height proposal))
            (< block-height (get end-height proposal))
        )
        false
    )
)

(define-read-only (proposal-passed (proposal-id uint))
    (match (get-proposal proposal-id)
        proposal (and
            (>= block-height (get end-height proposal))
            (> (get yes-votes proposal) (get no-votes proposal))
            (>= (+ (get yes-votes proposal) (get no-votes proposal)) 
                (var-get quorum-threshold))
        )
        false
    )
)

;; Public Functions
(define-public (create-proposal
    (title (string-utf8 100))
    (description (string-utf8 500))
)
    (let (
        (proposal-id (var-get proposal-nonce))
        (start-height block-height)
        (end-height (+ block-height (var-get voting-period)))
    )
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            start-height: start-height,
            end-height: end-height,
            yes-votes: u0,
            no-votes: u0,
            executed: false
        })
        
        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

(define-public (vote (proposal-id uint) (vote-yes bool))
    (let (
        (proposal (unwrap! (get-proposal proposal-id) err-not-found))
        (voter-power (get-voting-power tx-sender))
        (current-yes (get yes-votes proposal))
        (current-no (get no-votes proposal))
    )
        (asserts! (is-proposal-active proposal-id) err-proposal-ended)
        (asserts! (not (has-voted proposal-id tx-sender)) err-already-voted)
        
        ;; Record vote
        (map-set votes 
            {proposal-id: proposal-id, voter: tx-sender}
            {vote: vote-yes, weight: voter-power}
        )
        
        ;; Update vote counts
        (ok (map-set proposals proposal-id 
            (merge proposal {
                yes-votes: (if vote-yes (+ current-yes voter-power) current-yes),
                no-votes: (if vote-yes current-no (+ current-no voter-power))
            })
        ))
    )
)

(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (get-proposal proposal-id) err-not-found))
    )
        (asserts! (not (is-proposal-active proposal-id)) err-proposal-active)
        (asserts! (proposal-passed proposal-id) err-insufficient-votes)
        (asserts! (not (get executed proposal)) err-proposal-ended)
        
        ;; Mark as executed
        (ok (map-set proposals proposal-id 
            (merge proposal {executed: true})
        ))
    )
)

(define-public (set-voting-power (voter principal) (power uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set voting-power voter power))
    )
)

(define-public (update-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set voting-period new-period))
    )
)

(define-public (update-quorum (new-quorum uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set quorum-threshold new-quorum))
    )
)

;; Initialize owner voting power
(begin
    (map-set voting-power contract-owner u100)
)
