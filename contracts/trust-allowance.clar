(define-constant ERR-NOT-AUTHORIZED (err u600))
(define-constant ERR-ALLOWANCE-NOT-FOUND (err u601))
(define-constant ERR-WITHDRAWAL-TOO-SOON (err u602))
(define-constant ERR-INSUFFICIENT-BALANCE (err u603))
(define-constant ERR-INVALID-AMOUNT (err u604))
(define-constant ERR-INVALID-INTERVAL (err u605))
(define-constant ERR-ALLOWANCE-PAUSED (err u606))
(define-constant ERR-ALREADY-EXISTS (err u607))

(define-data-var allowance-counter uint u0)

(define-map allowances
  { allowance-id: uint }
  {
    grantor: principal,
    beneficiary: principal,
    amount-per-period: uint,
    interval-blocks: uint,
    last-withdrawal: uint,
    total-deposited: uint,
    total-withdrawn: uint,
    created-at: uint,
    paused: bool
  }
)

(define-map user-allowances
  { user: principal }
  { allowance-ids: (list 30 uint) }
)

(define-private (add-to-user-allowances (user principal) (allowance-id uint))
  (let ((current-allowances (default-to { allowance-ids: (list) }
                                        (map-get? user-allowances { user: user }))))
    (map-set user-allowances
      { user: user }
      { allowance-ids: (unwrap-panic (as-max-len? (append (get allowance-ids current-allowances) allowance-id) u30)) }
    )
  )
)

(define-public (create-allowance (beneficiary principal) (amount-per-period uint) (interval-blocks uint) (initial-deposit uint))
  (let ((allowance-id (+ (var-get allowance-counter) u1)))
    (asserts! (> amount-per-period u0) ERR-INVALID-AMOUNT)
    (asserts! (> interval-blocks u0) ERR-INVALID-INTERVAL)
    (asserts! (> initial-deposit u0) ERR-INVALID-AMOUNT)
    
    (try! (stx-transfer? initial-deposit tx-sender (as-contract tx-sender)))
    
    (map-set allowances
      { allowance-id: allowance-id }
      {
        grantor: tx-sender,
        beneficiary: beneficiary,
        amount-per-period: amount-per-period,
        interval-blocks: interval-blocks,
        last-withdrawal: stacks-block-height,
        total-deposited: initial-deposit,
        total-withdrawn: u0,
        created-at: stacks-block-height,
        paused: false
      }
    )
    
    (add-to-user-allowances beneficiary allowance-id)
    (add-to-user-allowances tx-sender allowance-id)
    (var-set allowance-counter allowance-id)
    
    (ok allowance-id)
  )
)

(define-public (withdraw-allowance (allowance-id uint))
  (let ((allowance-data (unwrap! (map-get? allowances { allowance-id: allowance-id }) ERR-ALLOWANCE-NOT-FOUND))
        (next-withdrawal-time (+ (get last-withdrawal allowance-data) (get interval-blocks allowance-data)))
        (available-balance (- (get total-deposited allowance-data) (get total-withdrawn allowance-data))))
    
    (asserts! (is-eq tx-sender (get beneficiary allowance-data)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get paused allowance-data)) ERR-ALLOWANCE-PAUSED)
    (asserts! (>= stacks-block-height next-withdrawal-time) ERR-WITHDRAWAL-TOO-SOON)
    (asserts! (>= available-balance (get amount-per-period allowance-data)) ERR-INSUFFICIENT-BALANCE)
    
    (try! (as-contract (stx-transfer? (get amount-per-period allowance-data) tx-sender (get beneficiary allowance-data))))
    
    (map-set allowances
      { allowance-id: allowance-id }
      (merge allowance-data { 
        last-withdrawal: stacks-block-height,
        total-withdrawn: (+ (get total-withdrawn allowance-data) (get amount-per-period allowance-data))
      })
    )
    
    (ok (get amount-per-period allowance-data))
  )
)

(define-public (deposit-to-allowance (allowance-id uint) (amount uint))
  (let ((allowance-data (unwrap! (map-get? allowances { allowance-id: allowance-id }) ERR-ALLOWANCE-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get grantor allowance-data)) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set allowances
      { allowance-id: allowance-id }
      (merge allowance-data { total-deposited: (+ (get total-deposited allowance-data) amount) })
    )
    
    (ok true)
  )
)

(define-public (toggle-pause (allowance-id uint))
  (let ((allowance-data (unwrap! (map-get? allowances { allowance-id: allowance-id }) ERR-ALLOWANCE-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get grantor allowance-data)) ERR-NOT-AUTHORIZED)
    
    (map-set allowances
      { allowance-id: allowance-id }
      (merge allowance-data { paused: (not (get paused allowance-data)) })
    )
    
    (ok (not (get paused allowance-data)))
  )
)

(define-public (adjust-allowance-amount (allowance-id uint) (new-amount uint))
  (let ((allowance-data (unwrap! (map-get? allowances { allowance-id: allowance-id }) ERR-ALLOWANCE-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get grantor allowance-data)) ERR-NOT-AUTHORIZED)
    (asserts! (> new-amount u0) ERR-INVALID-AMOUNT)
    
    (map-set allowances
      { allowance-id: allowance-id }
      (merge allowance-data { amount-per-period: new-amount })
    )
    
    (ok true)
  )
)

(define-read-only (get-allowance (allowance-id uint))
  (map-get? allowances { allowance-id: allowance-id })
)

(define-read-only (can-withdraw (allowance-id uint))
  (let ((allowance-data (unwrap! (map-get? allowances { allowance-id: allowance-id }) ERR-ALLOWANCE-NOT-FOUND))
        (next-withdrawal (+ (get last-withdrawal allowance-data) (get interval-blocks allowance-data)))
        (available-balance (- (get total-deposited allowance-data) (get total-withdrawn allowance-data))))
    (ok (and 
      (>= stacks-block-height next-withdrawal)
      (>= available-balance (get amount-per-period allowance-data))
      (not (get paused allowance-data))
    ))
  )
)

(define-read-only (get-user-allowances (user principal))
  (map-get? user-allowances { user: user })
)

(define-read-only (get-remaining-balance (allowance-id uint))
  (let ((allowance-data (unwrap! (map-get? allowances { allowance-id: allowance-id }) ERR-ALLOWANCE-NOT-FOUND)))
    (ok (- (get total-deposited allowance-data) (get total-withdrawn allowance-data)))
  )
)
