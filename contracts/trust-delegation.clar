(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-DELEGATION-NOT-FOUND (err u501))
(define-constant ERR-DELEGATION-EXPIRED (err u502))
(define-constant ERR-INVALID-EXPIRY (err u503))
(define-constant ERR-ALREADY-DELEGATED (err u504))

(define-map trust-delegations
  { trust-id: uint }
  {
    beneficiary: principal,
    delegate: principal,
    expiry-block: uint,
    created-at: uint
  }
)

(define-map delegate-registry
  { delegate: principal }
  { delegated-trust-ids: (list 30 uint) }
)

(define-private (add-to-delegate-registry (delegate principal) (trust-id uint))
  (let ((current-delegations (default-to { delegated-trust-ids: (list) }
                                         (map-get? delegate-registry { delegate: delegate }))))
    (map-set delegate-registry
      { delegate: delegate }
      { delegated-trust-ids: (unwrap-panic (as-max-len? (append (get delegated-trust-ids current-delegations) trust-id) u30)) }
    )
  )
)

(define-public (grant-delegation (trust-id uint) (delegate principal) (expiry-blocks uint))
  (let ((expiry-time (+ stacks-block-height expiry-blocks)))
    (asserts! (> expiry-blocks u0) ERR-INVALID-EXPIRY)
    (asserts! (is-none (map-get? trust-delegations { trust-id: trust-id })) ERR-ALREADY-DELEGATED)
    
    (map-set trust-delegations
      { trust-id: trust-id }
      {
        beneficiary: tx-sender,
        delegate: delegate,
        expiry-block: expiry-time,
        created-at: stacks-block-height
      }
    )
    
    (add-to-delegate-registry delegate trust-id)
    (ok true)
  )
)

(define-public (revoke-delegation (trust-id uint))
  (let ((delegation-data (unwrap! (map-get? trust-delegations { trust-id: trust-id }) ERR-DELEGATION-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get beneficiary delegation-data)) ERR-NOT-AUTHORIZED)
    
    (map-delete trust-delegations { trust-id: trust-id })
    (ok true)
  )
)

(define-public (delegate-withdraw (trust-id uint))
  (let ((delegation-data (unwrap! (map-get? trust-delegations { trust-id: trust-id }) ERR-DELEGATION-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get delegate delegation-data)) ERR-NOT-AUTHORIZED)
    (asserts! (< stacks-block-height (get expiry-block delegation-data)) ERR-DELEGATION-EXPIRED)
    
    (ok trust-id)
  )
)

(define-read-only (get-delegation (trust-id uint))
  (map-get? trust-delegations { trust-id: trust-id })
)

(define-read-only (is-delegation-active (trust-id uint))
  (match (map-get? trust-delegations { trust-id: trust-id })
    delegation-data (ok (< stacks-block-height (get expiry-block delegation-data)))
    ERR-DELEGATION-NOT-FOUND
  )
)

(define-read-only (get-delegated-trusts (delegate principal))
  (map-get? delegate-registry { delegate: delegate })
)
