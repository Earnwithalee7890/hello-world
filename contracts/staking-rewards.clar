;; Staking Rewards - Clarity 4
;; STX staking with time-locked tiers and yield distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u500))
(define-constant err-not-found (err u501))
(define-constant err-still-locked (err u502))
(define-constant err-insufficient-stake (err u503))
(define-constant err-invalid-tier (err u504))

;; Data Variables
(define-data-var total-staked uint u0)
(define-data-var reward-pool uint u0)
(define-data-var apr-bronze uint u800) ;; 8% APR
(define-data-var apr-silver uint u1200) ;; 12% APR
(define-data-var apr-gold uint u1800) ;; 18% APR

;; Tier lock periods (in blocks, ~10 min per block)
(define-data-var lock-period-bronze uint u4320) ;; ~30 days
(define-data-var lock-period-silver uint u8640) ;; ~60 days
(define-data-var lock-period-gold uint u17280) ;; ~120 days

;; Data Maps
(define-map stakes
    principal
    {
        amount: uint,
        tier: (string-ascii 10),
        staked-at: uint,
        last-claim: uint
    }
)

(define-map total-rewards-claimed principal uint)

;; Read-Only Functions
(define-read-only (get-stake (staker principal))
    (map-get? stakes staker)
)

(define-read-only (get-total-staked)
    (var-get total-staked)
)

(define-read-only (get-reward-pool)
    (var-get reward-pool)
)

(define-read-only (get-lock-period (tier (string-ascii 10)))
    (if (is-eq tier "gold")
        (var-get lock-period-gold)
        (if (is-eq tier "silver")
            (var-get lock-period-silver)
            (var-get lock-period-bronze)
        )
    )
)

(define-read-only (get-apr (tier (string-ascii 10)))
    (if (is-eq tier "gold")
        (var-get apr-gold)
        (if (is-eq tier "silver")
            (var-get apr-silver)
            (var-get apr-bronze)
        )
    )
)

(define-read-only (calculate-rewards (staker principal))
    (match (get-stake staker)
        stake-info
            (let (
                (amount (get amount stake-info))
                (tier (get tier stake-info))
                (last-claim (get last-claim stake-info))
                (blocks-elapsed (- block-height last-claim))
                (apr (get-apr tier))
                ;; Simplified: rewards per block = (amount * APR) / (100 * 52560 blocks/year)
                (rewards (/ (* (* amount apr) blocks-elapsed) u5256000))
            )
                (ok rewards)
            )
        (ok u0)
    )
)

(define-read-only (is-unlocked (staker principal))
    (match (get-stake staker)
        stake-info
            (let (
                (staked-at (get staked-at stake-info))
                (tier (get tier stake-info))
                (lock-period (get-lock-period tier))
                (unlock-height (+ staked-at lock-period))
            )
                (>= block-height unlock-height)
            )
        false
    )
)

;; Public Functions
(define-public (stake (amount uint) (tier (string-ascii 10)))
    (begin
        (asserts! (or (is-eq tier "bronze") (or (is-eq tier "silver") (is-eq tier "gold"))) 
            err-invalid-tier)
        
        ;; Transfer stake to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Record stake
        (map-set stakes tx-sender {
            amount: amount,
            tier: tier,
            staked-at: block-height,
            last-claim: block-height
        })
        
        (var-set total-staked (+ (var-get total-staked) amount))
        (ok true)
    )
)

(define-public (claim-rewards)
    (let (
        (rewards (unwrap! (calculate-rewards tx-sender) err-not-found))
        (stake-info (unwrap! (get-stake tx-sender) err-not-found))
        (current-pool (var-get reward-pool))
    )
        (asserts! (> rewards u0) err-insufficient-stake)
        (asserts! (>= current-pool rewards) err-insufficient-stake)
        
        ;; Update last claim
        (map-set stakes tx-sender 
            (merge stake-info {last-claim: block-height})
        )
        
        ;; Update totals
        (map-set total-rewards-claimed tx-sender 
            (+ (default-to u0 (map-get? total-rewards-claimed tx-sender)) rewards)
        )
        (var-set reward-pool (- current-pool rewards))
        
        ;; Transfer rewards
        (try! (as-contract (stx-transfer? rewards tx-sender tx-sender)))
        (ok rewards)
    )
)

(define-public (unstake)
    (let (
        (stake-info (unwrap! (get-stake tx-sender) err-not-found))
        (amount (get amount stake-info))
    )
        (asserts! (is-unlocked tx-sender) err-still-locked)
        
        ;; Claim any pending rewards first
        (try! (claim-rewards))
        
        ;; Remove stake
        (map-delete stakes tx-sender)
        (var-set total-staked (- (var-get total-staked) amount))
        
        ;; Return staked amount
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (ok amount)
    )
)

(define-public (fund-reward-pool (amount uint))
    (begin
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set reward-pool (+ (var-get reward-pool) amount))
        (ok true)
    )
)

(define-public (update-apr (bronze uint) (silver uint) (gold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set apr-bronze bronze)
        (var-set apr-silver silver)
        (var-set apr-gold gold)
        (ok true)
    )
)
