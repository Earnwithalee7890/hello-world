;; Milestone Tracker - Clarity 4
;; Track project milestones and trigger automated rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-completed (err u202))
(define-constant err-unauthorized (err u203))

;; Data Variables
(define-data-var milestone-nonce uint u0)

;; Data Maps
(define-map milestones 
    uint 
    {
        project-owner: principal,
        title: (string-utf8 100),
        reward: uint,
        completed: bool,
        deadline: uint,
        completor: (optional principal)
    }
)

(define-map project-milestones principal (list 20 uint))

;; Read-Only Functions
(define-read-only (get-milestone (milestone-id uint))
    (map-get? milestones milestone-id)
)

(define-read-only (get-project-milestones (project principal))
    (default-to (list) (map-get? project-milestones project))
)

(define-read-only (get-milestone-count)
    (var-get milestone-nonce)
)

;; Public Functions
(define-public (create-milestone 
    (title (string-utf8 100))
    (reward uint)
    (deadline uint)
)
    (let (
        (milestone-id (var-get milestone-nonce))
        (project-list (get-project-milestones tx-sender))
    )
        (map-set milestones milestone-id {
            project-owner: tx-sender,
            title: title,
            reward: reward,
            completed: false,
            deadline: deadline,
            completor: none
        })
        
        (map-set project-milestones tx-sender 
            (unwrap-panic (as-max-len? (append project-list milestone-id) u20))
        )
        
        (var-set milestone-nonce (+ milestone-id u1))
        (ok milestone-id)
    )
)

(define-public (complete-milestone (milestone-id uint))
    (let (
        (milestone (unwrap! (get-milestone milestone-id) err-not-found))
    )
        (asserts! (is-eq (get project-owner milestone) tx-sender) err-unauthorized)
        (asserts! (not (get completed milestone)) err-already-completed)
        
        (ok (map-set milestones milestone-id 
            (merge milestone {
                completed: true,
                completor: (some tx-sender)
            })
        ))
    )
)

(define-public (verify-milestone (milestone-id uint) (completor principal))
    (let (
        (milestone (unwrap! (get-milestone milestone-id) err-not-found))
    )
        (asserts! (is-eq (get project-owner milestone) tx-sender) err-unauthorized)
        (asserts! (not (get completed milestone)) err-already-completed)
        
        (ok (map-set milestones milestone-id 
            (merge milestone {
                completed: true,
                completor: (some completor)
            })
        ))
    )
)

(define-public (update-milestone-reward (milestone-id uint) (new-reward uint))
    (let (
        (milestone (unwrap! (get-milestone milestone-id) err-not-found))
    )
        (asserts! (is-eq (get project-owner milestone) tx-sender) err-unauthorized)
        (asserts! (not (get completed milestone)) err-already-completed)
        
        (ok (map-set milestones milestone-id 
            (merge milestone {reward: new-reward})
        ))
    )
)
