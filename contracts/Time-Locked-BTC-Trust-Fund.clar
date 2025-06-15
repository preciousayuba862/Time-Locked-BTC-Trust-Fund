(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-TRUST-NOT-FOUND (err u101))
(define-constant ERR-TRUST-LOCKED (err u102))
(define-constant ERR-INVALID-UNLOCK-TIME (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-TRUST-ALREADY-EXISTS (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-WITHDRAWAL-FAILED (err u107))

(define-data-var trust-counter uint u0)

(define-map trusts
  { trust-id: uint }
  {
    grantor: principal,
    beneficiary: principal,
    amount: uint,
    unlock-time: uint,
    created-at: uint,
    withdrawn: bool
  }
)

(define-map user-trusts
  { user: principal }
  { trust-ids: (list 100 uint) }
)

(define-map grantor-trusts
  { grantor: principal }
  { trust-ids: (list 100 uint) }
)

(define-private (get-current-time)
  stacks-block-height
)

(define-private (add-to-user-trusts (beneficiary principal) (trust-id uint))
  (let ((current-trusts (default-to { trust-ids: (list) } (map-get? user-trusts { user: beneficiary }))))
    (map-set user-trusts
      { user: beneficiary }
      { trust-ids: (unwrap-panic (as-max-len? (append (get trust-ids current-trusts) trust-id) u100)) }
    )
  )
)

(define-private (add-to-grantor-trusts (grantor principal) (trust-id uint))
  (let ((current-trusts (default-to { trust-ids: (list) } (map-get? grantor-trusts { grantor: grantor }))))
    (map-set grantor-trusts
      { grantor: grantor }
      { trust-ids: (unwrap-panic (as-max-len? (append (get trust-ids current-trusts) trust-id) u100)) }
    )
  )
)

(define-public (create-trust (beneficiary principal) (amount uint) (unlock-blocks uint))
  (let (
    (trust-id (+ (var-get trust-counter) u1))
    (unlock-time (+ (get-current-time) unlock-blocks))
  )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (> unlock-blocks u0) ERR-INVALID-UNLOCK-TIME)
    (asserts! (is-none (map-get? trusts { trust-id: trust-id })) ERR-TRUST-ALREADY-EXISTS)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set trusts
      { trust-id: trust-id }
      {
        grantor: tx-sender,
        beneficiary: beneficiary,
        amount: amount,
        unlock-time: unlock-time,
        created-at: (get-current-time),
        withdrawn: false
      }
    )
    
    (add-to-user-trusts beneficiary trust-id)
    (add-to-grantor-trusts tx-sender trust-id)
    (var-set trust-counter trust-id)
    
    (ok trust-id)
  )
)

(define-public (withdraw-trust (trust-id uint))
  (let (
    (trust-data (unwrap! (map-get? trusts { trust-id: trust-id }) ERR-TRUST-NOT-FOUND))
    (current-time (get-current-time))
  )
    (asserts! (is-eq tx-sender (get beneficiary trust-data)) ERR-NOT-AUTHORIZED)
    (asserts! (>= current-time (get unlock-time trust-data)) ERR-TRUST-LOCKED)
    (asserts! (not (get withdrawn trust-data)) ERR-WITHDRAWAL-FAILED)
    
    (try! (as-contract (stx-transfer? (get amount trust-data) tx-sender (get beneficiary trust-data))))
    
    (map-set trusts
      { trust-id: trust-id }
      (merge trust-data { withdrawn: true })
    )
    
    (ok (get amount trust-data))
  )
)

(define-public (emergency-withdraw (trust-id uint))
  (let (
    (trust-data (unwrap! (map-get? trusts { trust-id: trust-id }) ERR-TRUST-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get grantor trust-data)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get withdrawn trust-data)) ERR-WITHDRAWAL-FAILED)
    
    (try! (as-contract (stx-transfer? (get amount trust-data) tx-sender (get grantor trust-data))))
    
    (map-set trusts
      { trust-id: trust-id }
      (merge trust-data { withdrawn: true })
    )
    
    (ok (get amount trust-data))
  )
)

(define-read-only (get-trust (trust-id uint))
  (map-get? trusts { trust-id: trust-id })
)

(define-read-only (get-trust-status (trust-id uint))
  (let (
    (trust-data (unwrap! (map-get? trusts { trust-id: trust-id }) ERR-TRUST-NOT-FOUND))
    (current-time (get-current-time))
  )
    (ok {
      trust-id: trust-id,
      grantor: (get grantor trust-data),
      beneficiary: (get beneficiary trust-data),
      amount: (get amount trust-data),
      unlock-time: (get unlock-time trust-data),
      created-at: (get created-at trust-data),
      withdrawn: (get withdrawn trust-data),
      is-unlocked: (>= current-time (get unlock-time trust-data)),
      blocks-remaining: (if (>= current-time (get unlock-time trust-data)) u0 (- (get unlock-time trust-data) current-time))
    })
  )
)

(define-read-only (get-user-trusts (user principal))
  (map-get? user-trusts { user: user })
)

(define-read-only (get-grantor-trusts (grantor principal))
  (map-get? grantor-trusts { grantor: grantor })
)

(define-read-only (get-total-trusts)
  (var-get trust-counter)
)

(define-read-only (is-trust-unlocked (trust-id uint))
  (let (
    (trust-data (unwrap! (map-get? trusts { trust-id: trust-id }) ERR-TRUST-NOT-FOUND))
    (current-time (get-current-time))
  )
    (ok (>= current-time (get unlock-time trust-data)))
  )
)

(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (calculate-unlock-time (blocks-from-now uint))
  (+ (get-current-time) blocks-from-now)
)
