(define-constant ERR-GIFT-CARD-NOT-FOUND (err u400))
(define-constant ERR-GIFT-CARD-EXPIRED (err u401))
(define-constant ERR-GIFT-CARD-ALREADY-CLAIMED (err u402))
(define-constant ERR-INVALID-AMOUNT (err u403))
(define-constant ERR-INVALID-EXPIRY (err u404))
(define-constant ERR-NOT-AUTHORIZED (err u405))

(define-data-var gift-card-counter uint u0)

(define-map gift-cards
  { code: uint }
  {
    creator: principal,
    amount: uint,
    expiry-block: uint,
    claimed: bool,
    created-at: uint,
    message: (string-ascii 100)
  }
)

(define-map user-gift-cards
  { user: principal }
  { codes: (list 20 uint) }
)

(define-private (add-to-user-cards (user principal) (code uint))
  (let ((current-cards (default-to { codes: (list) } 
                                  (map-get? user-gift-cards { user: user }))))
    (map-set user-gift-cards
      { user: user }
      { codes: (unwrap-panic (as-max-len? (append (get codes current-cards) code) u20)) }
    )
  )
)

(define-public (create-gift-card (amount uint) (expiry-blocks uint) (message (string-ascii 100)))
  (let ((code (+ (var-get gift-card-counter) u1))
        (expiry-time (+ stacks-block-height expiry-blocks)))
    
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (> expiry-blocks u0) ERR-INVALID-EXPIRY)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set gift-cards
      { code: code }
      {
        creator: tx-sender,
        amount: amount,
        expiry-block: expiry-time,
        claimed: false,
        created-at: stacks-block-height,
        message: message
      }
    )
    
    (add-to-user-cards tx-sender code)
    (var-set gift-card-counter code)
    
    (ok code)
  )
)

(define-public (claim-gift-card (code uint))
  (let ((card-data (unwrap! (map-get? gift-cards { code: code }) ERR-GIFT-CARD-NOT-FOUND)))
    
    (asserts! (< stacks-block-height (get expiry-block card-data)) ERR-GIFT-CARD-EXPIRED)
    (asserts! (not (get claimed card-data)) ERR-GIFT-CARD-ALREADY-CLAIMED)
    
    (try! (as-contract (stx-transfer? (get amount card-data) tx-sender tx-sender)))
    
    (map-set gift-cards
      { code: code }
      (merge card-data { claimed: true })
    )
    
    (ok (get amount card-data))
  )
)

(define-read-only (get-gift-card (code uint))
  (map-get? gift-cards { code: code })
)

(define-read-only (is-gift-card-valid (code uint))
  (let ((card-data (unwrap! (map-get? gift-cards { code: code }) ERR-GIFT-CARD-NOT-FOUND)))
    (ok (and (< stacks-block-height (get expiry-block card-data))
             (not (get claimed card-data))))
  )
)

(define-read-only (get-user-gift-cards (user principal))
  (map-get? user-gift-cards { user: user })
)
