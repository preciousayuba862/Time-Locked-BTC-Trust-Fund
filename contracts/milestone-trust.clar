(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-MILESTONE-TRUST-NOT-FOUND (err u301))
(define-constant ERR-MILESTONE-NOT-UNLOCKED (err u302))
(define-constant ERR-MILESTONE-ALREADY-CLAIMED (err u303))
(define-constant ERR-INVALID-MILESTONE-COUNT (err u304))
(define-constant ERR-INVALID-AMOUNT (err u305))
(define-constant ERR-ALREADY-EXISTS (err u306))

(define-data-var milestone-trust-counter uint u0)

(define-map milestone-trusts
  { trust-id: uint }
  {
    grantor: principal,
    beneficiary: principal,
    total-amount: uint,
    milestone-count: uint,
    amount-per-milestone: uint,
    base-unlock-time: uint,
    milestone-interval: uint,
    created-at: uint
  }
)

(define-map milestone-claims
  { trust-id: uint, milestone-index: uint }
  { claimed: bool, claim-time: uint }
)

(define-map user-milestone-trusts
  { user: principal }
  { trust-ids: (list 50 uint) }
)

(define-private (add-to-user-milestone-trusts (user principal) (trust-id uint))
  (let ((current-trusts (default-to { trust-ids: (list) } 
                                   (map-get? user-milestone-trusts { user: user }))))
    (map-set user-milestone-trusts
      { user: user }
      { trust-ids: (unwrap-panic (as-max-len? (append (get trust-ids current-trusts) trust-id) u50)) }
    )
  )
)

(define-public (create-milestone-trust 
  (beneficiary principal) 
  (total-amount uint) 
  (milestone-count uint)
  (first-unlock-blocks uint)
  (interval-blocks uint))
  (let ((trust-id (+ (var-get milestone-trust-counter) u1))
        (amount-per-milestone (/ total-amount milestone-count)))
    
    (asserts! (> total-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (and (> milestone-count u0) (<= milestone-count u10)) ERR-INVALID-MILESTONE-COUNT)
    (asserts! (> first-unlock-blocks u0) ERR-INVALID-AMOUNT)
    (asserts! (> interval-blocks u0) ERR-INVALID-AMOUNT)
    
    (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))
    
    (map-set milestone-trusts
      { trust-id: trust-id }
      {
        grantor: tx-sender,
        beneficiary: beneficiary,
        total-amount: total-amount,
        milestone-count: milestone-count,
        amount-per-milestone: amount-per-milestone,
        base-unlock-time: (+ stacks-block-height first-unlock-blocks),
        milestone-interval: interval-blocks,
        created-at: stacks-block-height
      }
    )
    
    (add-to-user-milestone-trusts beneficiary trust-id)
    (add-to-user-milestone-trusts tx-sender trust-id)
    (var-set milestone-trust-counter trust-id)
    
    (ok trust-id)
  )
)

(define-public (claim-milestone (trust-id uint) (milestone-index uint))
  (let ((trust-data (unwrap! (map-get? milestone-trusts { trust-id: trust-id }) ERR-MILESTONE-TRUST-NOT-FOUND))
        (unlock-time (+ (get base-unlock-time trust-data) (* milestone-index (get milestone-interval trust-data)))))
    
    (asserts! (is-eq tx-sender (get beneficiary trust-data)) ERR-NOT-AUTHORIZED)
    (asserts! (< milestone-index (get milestone-count trust-data)) ERR-MILESTONE-TRUST-NOT-FOUND)
    (asserts! (>= stacks-block-height unlock-time) ERR-MILESTONE-NOT-UNLOCKED)
    (asserts! (is-none (map-get? milestone-claims { trust-id: trust-id, milestone-index: milestone-index })) ERR-MILESTONE-ALREADY-CLAIMED)
    
    (try! (as-contract (stx-transfer? (get amount-per-milestone trust-data) tx-sender (get beneficiary trust-data))))
    
    (map-set milestone-claims
      { trust-id: trust-id, milestone-index: milestone-index }
      { claimed: true, claim-time: stacks-block-height }
    )
    
    (ok (get amount-per-milestone trust-data))
  )
)

(define-read-only (get-milestone-trust (trust-id uint))
  (map-get? milestone-trusts { trust-id: trust-id })
)

(define-read-only (is-milestone-claimable (trust-id uint) (milestone-index uint))
  (let ((trust-data (unwrap! (map-get? milestone-trusts { trust-id: trust-id }) ERR-MILESTONE-TRUST-NOT-FOUND))
        (unlock-time (+ (get base-unlock-time trust-data) (* milestone-index (get milestone-interval trust-data)))))
    (ok (and (>= stacks-block-height unlock-time)
             (is-none (map-get? milestone-claims { trust-id: trust-id, milestone-index: milestone-index }))))
  )
)

(define-read-only (get-milestone-status (trust-id uint))
  (map-get? milestone-trusts { trust-id: trust-id })
)

(define-read-only (get-user-milestone-trusts (user principal))
  (map-get? user-milestone-trusts { user: user })
)