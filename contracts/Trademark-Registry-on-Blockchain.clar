(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u1))
(define-constant ERR_TRADEMARK_EXISTS (err u2))
(define-constant ERR_TRADEMARK_NOT_FOUND (err u3))
(define-constant ERR_INVALID_OWNER (err u4))
(define-constant ERR_INVALID_HASH (err u5))
(define-constant ERR_INVALID_NAME (err u6))

(define-map trademarks
  { name: (string-ascii 50) }
  {
    owner: principal,
    content-hash: (buff 32),
    registered-at: uint,
    expires-at: uint,
    is-active: bool
  }
) 

(define-map trademark-owners
  { owner: principal }
  { trademark-count: uint }
)

(define-map trademark-hashes
  { hash: (buff 32) }
  { name: (string-ascii 50) }
)

(define-data-var total-trademarks uint u0)
(define-data-var registration-fee uint u1000000)
(define-data-var renewal-period uint u52560)

(define-public (register-trademark (name (string-ascii 50)) (content-hash (buff 32)))
  (let (
    (existing-trademark (map-get? trademarks { name: name }))
    (existing-hash (map-get? trademark-hashes { hash: content-hash }))
    (current-height stacks-block-height)
    (expires-at (+ current-height (var-get renewal-period)))
  )
    (asserts! (> (len name) u0) ERR_INVALID_NAME)
    (asserts! (> (len content-hash) u0) ERR_INVALID_HASH)
    (asserts! (is-none existing-trademark) ERR_TRADEMARK_EXISTS)
    (asserts! (is-none existing-hash) ERR_TRADEMARK_EXISTS)
    
    (try! (stx-transfer? (var-get registration-fee) tx-sender CONTRACT_OWNER))
    
    (map-set trademarks
      { name: name }
      {
        owner: tx-sender,
        content-hash: content-hash,
        registered-at: current-height,
        expires-at: expires-at,
        is-active: true
      }
    )
    
    (map-set trademark-hashes
      { hash: content-hash }
      { name: name }
    )
    
    (map-set trademark-owners
      { owner: tx-sender }
      { trademark-count: (+ (get-owner-trademark-count tx-sender) u1) }
    )
    
    (var-set total-trademarks (+ (var-get total-trademarks) u1))
    (ok name)
  )
)

(define-public (renew-trademark (name (string-ascii 50)))
  (let (
    (trademark (unwrap! (map-get? trademarks { name: name }) ERR_TRADEMARK_NOT_FOUND))
    (current-height stacks-block-height)
    (new-expires-at (+ current-height (var-get renewal-period)))
  )
    (asserts! (is-eq (get owner trademark) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active trademark) ERR_TRADEMARK_NOT_FOUND)
    
    (try! (stx-transfer? (var-get registration-fee) tx-sender CONTRACT_OWNER))
    
    (map-set trademarks
      { name: name }
      (merge trademark { expires-at: new-expires-at })
    )
    (ok true)
  )
)

(define-public (transfer-trademark (name (string-ascii 50)) (new-owner principal))
  (let (
    (trademark (unwrap! (map-get? trademarks { name: name }) ERR_TRADEMARK_NOT_FOUND))
    (current-owner (get owner trademark))
  )
    (asserts! (is-eq current-owner tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active trademark) ERR_TRADEMARK_NOT_FOUND)
    
    (map-set trademarks
      { name: name }
      (merge trademark { owner: new-owner })
    )
    
    (map-set trademark-owners
      { owner: current-owner }
      { trademark-count: (- (get-owner-trademark-count current-owner) u1) }
    )
    
    (map-set trademark-owners
      { owner: new-owner }
      { trademark-count: (+ (get-owner-trademark-count new-owner) u1) }
    )
    (ok true)
  )
)

(define-public (deactivate-trademark (name (string-ascii 50)))
  (let (
    (trademark (unwrap! (map-get? trademarks { name: name }) ERR_TRADEMARK_NOT_FOUND))
  )
    (asserts! (is-eq (get owner trademark) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active trademark) ERR_TRADEMARK_NOT_FOUND)
    
    (map-set trademarks
      { name: name }
      (merge trademark { is-active: false })
    )
    (ok true)
  )
)

(define-public (update-registration-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set registration-fee new-fee)
    (ok true)
  )
)

(define-public (update-renewal-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set renewal-period new-period)
    (ok true)
  )
)

(define-read-only (get-trademark (name (string-ascii 50)))
  (map-get? trademarks { name: name })
)

(define-read-only (get-trademark-by-hash (content-hash (buff 32)))
  (match (map-get? trademark-hashes { hash: content-hash })
    trademark-info (map-get? trademarks { name: (get name trademark-info) })
    none
  )
)

(define-read-only (is-trademark-available (name (string-ascii 50)))
  (is-none (map-get? trademarks { name: name }))
)

(define-read-only (is-hash-available (content-hash (buff 32)))
  (is-none (map-get? trademark-hashes { hash: content-hash }))
)

(define-read-only (get-owner-trademark-count (owner principal))
  (default-to u0
    (get trademark-count (map-get? trademark-owners { owner: owner }))
  )
)

(define-read-only (get-total-trademarks)
  (var-get total-trademarks)
)

(define-read-only (get-registration-fee)
  (var-get registration-fee)
)

(define-read-only (get-renewal-period)
  (var-get renewal-period)
)

(define-read-only (is-trademark-expired (name (string-ascii 50)))
  (match (map-get? trademarks { name: name })
    trademark (> stacks-block-height (get expires-at trademark))
    true
  )
)

(define-read-only (get-trademark-status (name (string-ascii 50)))
  (match (map-get? trademarks { name: name })
    trademark {
      exists: true,
      is-active: (get is-active trademark),
      is-expired: (> stacks-block-height (get expires-at trademark)),
      owner: (get owner trademark),
      registered-at: (get registered-at trademark),
      expires-at: (get expires-at trademark)
    }
    {
      exists: false,
      is-active: false,
      is-expired: false,
      owner: CONTRACT_OWNER,
      registered-at: u0,
      expires-at: u0
    }
  )
)
