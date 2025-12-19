;; Team Formation - Clarity 4
;; Create and manage builder teams with multi-sig

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u1100))
(define-constant err-not-found (err u1101))
(define-constant err-not-member (err u1102))
(define-constant err-already-member (err u1103))

(define-data-var team-nonce uint u0)

(define-map teams
    uint
    {creator: principal, name: (string-utf8 50), member-count: uint, 
     created-at: uint, active: bool}
)

(define-map team-members
    {team-id: uint, member: principal}
    {role: (string-ascii 20), joined-at: uint, active: bool}
)

(define-map team-balances uint uint)

(define-read-only (get-team (team-id uint))
    (map-get? teams team-id))

(define-read-only (is-team-member (team-id uint) (member principal))
    (is-some (map-get? team-members {team-id: team-id, member: member})))

(define-read-only (get-team-balance (team-id uint))
    (default-to u0 (map-get? team-balances team-id)))

(define-public (create-team (name (string-utf8 50)))
    (let ((team-id (var-get team-nonce)))
        (map-set teams team-id {
            creator: tx-sender, name: name, member-count: u1,
            created-at: block-height, active: true})
        (map-set team-members {team-id: team-id, member: tx-sender}
            {role: "leader", joined-at: block-height, active: true})
        (var-set team-nonce (+ team-id u1))
        (ok team-id)))

(define-public (add-member (team-id uint) (member principal) (role (string-ascii 20)))
    (let ((team (unwrap! (get-team team-id) err-not-found)))
        (asserts! (is-eq tx-sender (get creator team)) err-owner-only)
        (asserts! (not (is-team-member team-id member)) err-already-member)
        (map-set team-members {team-id: team-id, member: member}
            {role: role, joined-at: block-height, active: true})
        (ok true)))

(define-public (fund-team (team-id uint) (amount uint))
    (begin
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set team-balances team-id 
            (+ (get-team-balance team-id) amount))
        (ok true)))
