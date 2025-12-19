;; Achievement NFTs - Clarity 4 (SIP-009)
;; Mint achievement badges as NFTs with rarity tiers

;; SIP-009 NFT Trait
(impl-trait 'SP2PABAF9FTAJYNFZH93XENAJ8FVY99RRM50D2JG9.nft-trait.nft-trait)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u600))
(define-constant err-not-found (err u601))
(define-constant err-not-authorized (err u602))
(define-constant err-already-minted (err u603))

;; NFT Definition
(define-non-fungible-token achievement-badge uint)

;; Data Variables
(define-data-var last-token-id uint u0)
(define-data-var base-uri (string-ascii 100) "https://achievements.stacks.builders/")

;; Data Maps
(define-map token-metadata
    uint
    {
        name: (string-utf8 50),
        rarity: (string-ascii 10),
        achievement-type: (string-ascii 30),
        minted-at: uint
    }
)

(define-map user-achievements
    {user: principal, achievement-type: (string-ascii 30)}
    bool
)

(define-map authorized-minters principal bool)

;; SIP-009 Functions
(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

(define-read-only (get-token-uri (token-id uint))
    (ok (some (concat (var-get base-uri) (int-to-ascii token-id))))
)

(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? achievement-badge token-id))
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-not-authorized)
        (nft-transfer? achievement-badge token-id sender recipient)
    )
)

;; Custom Functions
(define-read-only (get-token-metadata (token-id uint))
    (map-get? token-metadata token-id)
)

(define-read-only (has-achievement (user principal) (achievement-type (string-ascii 30)))
    (default-to false (map-get? user-achievements {user: user, achievement-type: achievement-type}))
)

(define-read-only (is-authorized-minter (minter principal))
    (default-to false (map-get? authorized-minters minter))
)

(define-public (mint-achievement
    (recipient principal)
    (name (string-utf8 50))
    (achievement-type (string-ascii 30))
    (rarity (string-ascii 10))
)
    (let (
        (token-id (+ (var-get last-token-id) u1))
    )
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (is-authorized-minter tx-sender)
        ) err-not-authorized)
        
        (asserts! (not (has-achievement recipient achievement-type)) err-already-minted)
        
        ;; Mint NFT
        (try! (nft-mint? achievement-badge token-id recipient))
        
        ;; Store metadata
        (map-set token-metadata token-id {
            name: name,
            rarity: rarity,
            achievement-type: achievement-type,
            minted-at: block-height
        })
        
        ;; Mark achievement as earned
        (map-set user-achievements 
            {user: recipient, achievement-type: achievement-type}
            true
        )
        
        (var-set last-token-id token-id)
        (ok token-id)
    )
)

(define-public (batch-mint-achievements
    (recipients (list 10 principal))
    (achievement-type (string-ascii 30))
    (name (string-utf8 50))
    (rarity (string-ascii 10))
)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map mint-single-achievement 
            (map create-achievement-data recipients)
        ))
    )
)

(define-private (create-achievement-data (recipient principal))
    {recipient: recipient}
)

(define-private (mint-single-achievement (data {recipient: principal}))
    (mint-achievement 
        (get recipient data)
        u"Builder Badge"
        "first-commit"
        "common"
    )
)

(define-public (authorize-minter (minter principal) (authorized bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-minters minter authorized))
    )
)

(define-public (set-base-uri (new-uri (string-ascii 100)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set base-uri new-uri))
    )
)

;; Helper function to convert uint to ascii
(define-private (int-to-ascii (n uint))
    (unwrap-panic (element-at "0123456789" n))
)

;; Initialize
(begin
    (map-set authorized-minters contract-owner true)
)
