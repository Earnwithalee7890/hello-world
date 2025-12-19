;; Simple AMM - Clarity 4
;; Automated market maker with constant product formula

(define-constant contract-owner tx-sender)
(define-constant err-insufficient-liquidity (err u6000))
(define-constant err-slippage-too-high (err u6001))

(define-data-var reserve-stx uint u0)
(define-data-var reserve-token uint u0)
(define-data-var total-liquidity uint u0)
(define-data-var fee-percent uint u30) ;; 0.3%

(define-map liquidity-providers principal uint)

(define-read-only (get-reserves)
    {stx: (var-get reserve-stx), token: (var-get reserve-token)}
)

(define-read-only (get-liquidity (provider principal))
    (default-to u0 (map-get? liquidity-providers provider))
)

(define-read-only (quote-swap-output (input-amount uint) (input-is-stx bool))
    (let (
        (reserve-in (if input-is-stx (var-get reserve-stx) (var-get reserve-token)))
        (reserve-out (if input-is-stx (var-get reserve-token) (var-get reserve-stx)))
        (input-with-fee (- input-amount (/ (* input-amount (var-get fee-percent)) u10000)))
        (numerator (* input-with-fee reserve-out))
        (denominator (+ reserve-in input-with-fee))
    )
        (if (> denominator u0)
            (ok (/ numerator denominator))
            err-insufficient-liquidity
        )
    )
)

(define-public (add-liquidity (stx-amount uint) (token-amount uint))
    (let (
        (current-stx (var-get reserve-stx))
        (current-token (var-get reserve-token))
        (liquidity-minted (if (is-eq (var-get total-liquidity) u0)
            (sqrti (* stx-amount token-amount))
            (/ (* stx-amount (var-get total-liquidity)) current-stx)
        ))
    )
        (try! (stx-transfer? stx-amount tx-sender (as-contract tx-sender)))
        ;; In production, transfer token-amount of custom token
        
        (var-set reserve-stx (+ current-stx stx-amount))
        (var-set reserve-token (+ current-token token-amount))
        (var-set total-liquidity (+ (var-get total-liquidity) liquidity-minted))
        
        (map-set liquidity-providers tx-sender 
            (+ (get-liquidity tx-sender) liquidity-minted)
        )
        (ok liquidity-minted)
    )
)

(define-public (swap-stx-for-token (stx-in uint) (min-token-out uint))
    (let (
        (token-out (unwrap! (quote-swap-output stx-in true) err-insufficient-liquidity))
    )
        (asserts! (>= token-out min-token-out) err-slippage-too-high)
        
        (try! (stx-transfer? stx-in tx-sender (as-contract tx-sender)))
        ;; In production, transfer token-out to user
        
        (var-set reserve-stx (+ (var-get reserve-stx) stx-in))
        (var-set reserve-token (- (var-get reserve-token) token-out))
        (ok token-out)
    )
)

(define-public (remove-liquidity (liquidity-amount uint))
    (let (
        (total-liq (var-get total-liquidity))
        (stx-out (/ (* liquidity-amount (var-get reserve-stx)) total-liq))
        (token-out (/ (* liquidity-amount (var-get reserve-token)) total-liq))
    )
        (asserts! (>= (get-liquidity tx-sender) liquidity-amount) err-insufficient-liquidity)
        
        (map-set liquidity-providers tx-sender 
            (- (get-liquidity tx-sender) liquidity-amount)
        )
        (var-set total-liquidity (- total-liq liquidity-amount))
        (var-set reserve-stx (- (var-get reserve-stx) stx-out))
        (var-set reserve-token (- (var-get reserve-token) token-out))
        
        (try! (as-contract (stx-transfer? stx-out tx-sender tx-sender)))
        (ok {stx: stx-out, token: token-out})
    )
)

(define-private (sqrti (n uint))
    (if (<= n u1)
        n
        (let ((x (/ n u2)))
            x
        )
    )
)
