;; QuestGuild - An Adventure Quest Registry and Completion System
;; This contract allows quest-givers and adventurers to register quests on the blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-found (err u103))
(define-constant err-invalid-adventurer (err u104))
(define-constant err-already-accepted (err u105))
(define-constant err-not-accepted (err u106))

;; Data Variables
(define-data-var quest-counter uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map quests
    uint
    {
        quest-giver: principal,
        adventurer: principal,
        quest-description: (string-utf8 500),
        creation-block: uint,
        reward-info: (string-utf8 100),
        accepted-by-giver: bool,
        accepted-by-adventurer: bool,
        active: bool
    }
)

(define-map user-quests
    principal
    (list 10 uint)
)

(define-map quest-companions
    uint
    (list 5 principal)
)

;; Read-only functions
(define-read-only (get-quest (quest-id uint))
    (map-get? quests quest-id)
)

(define-read-only (get-user-quests (user principal))
    (default-to (list) (map-get? user-quests user))
)

(define-read-only (get-quest-companions (quest-id uint))
    (default-to (list) (map-get? quest-companions quest-id))
)

(define-read-only (get-quest-counter)
    (ok (var-get quest-counter))
)

(define-read-only (is-contract-paused)
    (ok (var-get contract-paused))
)

(define-read-only (is-quest-fully-accepted (quest-id uint))
    (match (map-get? quests quest-id)
        quest-data (ok (and (get accepted-by-giver quest-data) 
                            (get accepted-by-adventurer quest-data)))
        (err err-not-found)
    )
)

;; Private functions
(define-private (is-quest-member (quest-id uint) (user principal))
    (match (map-get? quests quest-id)
        quest-data (or (is-eq user (get quest-giver quest-data))
                       (is-eq user (get adventurer quest-data)))
        false
    )
)

(define-private (add-quest-to-user (user principal) (quest-id uint))
    (let
        (
            (current-quests (default-to (list) (map-get? user-quests user)))
        )
        (map-set user-quests user (unwrap-panic (as-max-len? (append current-quests quest-id) u10)))
    )
)

;; Public functions
(define-public (create-quest 
    (adventurer principal)
    (quest-description (string-utf8 500))
    (reward-info (string-utf8 100))
)
    (let
        (
            (new-quest-id (+ (var-get quest-counter) u1))
            (quest-giver tx-sender)
        )
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (not (is-eq quest-giver adventurer)) err-invalid-adventurer)
        
        (map-set quests new-quest-id {
            quest-giver: quest-giver,
            adventurer: adventurer,
            quest-description: quest-description,
            creation-block: stacks-block-height,
            reward-info: reward-info,
            accepted-by-giver: true,
            accepted-by-adventurer: false,
            active: true
        })
        
        (add-quest-to-user quest-giver new-quest-id)
        (add-quest-to-user adventurer new-quest-id)
        
        (var-set quest-counter new-quest-id)
        (ok new-quest-id)
    )
)

(define-public (accept-quest (quest-id uint))
    (let
        (
            (quest-data (unwrap! (map-get? quests quest-id) err-not-found))
            (acceptor tx-sender)
        )
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (is-quest-member quest-id acceptor) err-not-authorized)
        
        (if (is-eq acceptor (get quest-giver quest-data))
            (begin
                (asserts! (not (get accepted-by-giver quest-data)) err-already-accepted)
                (map-set quests quest-id (merge quest-data { accepted-by-giver: true }))
                (ok true)
            )
            (begin
                (asserts! (not (get accepted-by-adventurer quest-data)) err-already-accepted)
                (map-set quests quest-id (merge quest-data { accepted-by-adventurer: true }))
                (ok true)
            )
        )
    )
)

(define-public (add-companion (quest-id uint) (companion principal))
    (let
        (
            (quest-data (unwrap! (map-get? quests quest-id) err-not-found))
            (current-companions (default-to (list) (map-get? quest-companions quest-id)))
        )
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (is-quest-member quest-id tx-sender) err-not-authorized)
        (asserts! (and (get accepted-by-giver quest-data) 
                      (get accepted-by-adventurer quest-data)) err-not-accepted)
        
        (map-set quest-companions quest-id 
            (unwrap-panic (as-max-len? (append current-companions companion) u5)))
        (ok true)
    )
)

(define-public (deactivate-quest (quest-id uint))
    (let
        (
            (quest-data (unwrap! (map-get? quests quest-id) err-not-found))
        )
        (asserts! (is-quest-member quest-id tx-sender) err-not-authorized)
        (asserts! (get active quest-data) err-not-found)
        
        (map-set quests quest-id (merge quest-data { active: false }))
        (ok true)
    )
)

;; Admin functions
(define-public (toggle-pause)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set contract-paused (not (var-get contract-paused)))
        (ok (var-get contract-paused))
    )
)