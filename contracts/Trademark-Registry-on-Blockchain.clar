(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u1))
(define-constant ERR_TRADEMARK_EXISTS (err u2))
(define-constant ERR_TRADEMARK_NOT_FOUND (err u3))
(define-constant ERR_INVALID_OWNER (err u4))
(define-constant ERR_INVALID_HASH (err u5))
(define-constant ERR_INVALID_NAME (err u6))

(define-constant ERR_DISPUTE_EXISTS (err u7))
(define-constant ERR_DISPUTE_NOT_FOUND (err u8))
(define-constant ERR_ALREADY_VOTED (err u9))
(define-constant ERR_DISPUTE_ENDED (err u10))
(define-constant ERR_INSUFFICIENT_STAKE (err u11))

(define-constant ERR_LICENSE_EXISTS (err u12))
(define-constant ERR_LICENSE_NOT_FOUND (err u13))
(define-constant ERR_LICENSE_EXPIRED (err u14))
(define-constant ERR_NOT_LICENSEE (err u15))
(define-constant ERR_SELF_LICENSE (err u16))

(define-constant ERR_ESCROW_EXISTS (err u20))
(define-constant ERR_ESCROW_NOT_FOUND (err u21))
(define-constant ERR_NOT_SELLER (err u22))
(define-constant ERR_NOT_BUYER (err u23))
(define-constant ERR_INVALID_PRICE (err u24))

(define-constant ERR_PORTFOLIO_EXISTS (err u30))
(define-constant ERR_PORTFOLIO_NOT_FOUND (err u31))
(define-constant ERR_NOT_PORTFOLIO_OWNER (err u32))
(define-constant ERR_TRADEMARK_IN_PORTFOLIO (err u33))
(define-constant ERR_PORTFOLIO_LIMIT (err u34))

(define-data-var dispute-stake uint u500000)
(define-data-var voting-period uint u1008)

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

(define-map disputes
  { dispute-id: uint }
  {
    trademark-name: (string-ascii 50),
    challenger: principal,
    stake: uint,
    votes-for: uint,
    votes-against: uint,
    created-at: uint,
    ends-at: uint,
    resolved: bool
  }
)

(define-map dispute-votes
  { dispute-id: uint, voter: principal }
  { vote: bool, stake: uint }
)

(define-data-var next-dispute-id uint u1)

(define-public (create-dispute (trademark-name (string-ascii 50)) (evidence (string-ascii 200)))
  (let (
    (trademark (unwrap! (map-get? trademarks { name: trademark-name }) ERR_TRADEMARK_NOT_FOUND))
    (dispute-id (var-get next-dispute-id))
    (stake-amount (var-get dispute-stake))
    (current-height stacks-block-height)
    (end-height (+ current-height (var-get voting-period)))
  )
    (asserts! (not (is-eq (get owner trademark) tx-sender)) ERR_UNAUTHORIZED)
    (asserts! (get is-active trademark) ERR_TRADEMARK_NOT_FOUND)
    (asserts! (is-none (get-active-dispute trademark-name)) ERR_DISPUTE_EXISTS)
    
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    
    (map-set disputes
      { dispute-id: dispute-id }
      {
        trademark-name: trademark-name,
        challenger: tx-sender,
        stake: stake-amount,
        votes-for: u0,
        votes-against: u0,
        created-at: current-height,
        ends-at: end-height,
        resolved: false
      }
    )
    
    (var-set next-dispute-id (+ dispute-id u1))
    (ok dispute-id)
  )
)

(define-public (vote-on-dispute (dispute-id uint) (support bool) (vote-stake uint))
  (let (
    (dispute (unwrap! (map-get? disputes { dispute-id: dispute-id }) ERR_DISPUTE_NOT_FOUND))
    (current-height stacks-block-height)
  )
    (asserts! (< current-height (get ends-at dispute)) ERR_DISPUTE_ENDED)
    (asserts! (not (get resolved dispute)) ERR_DISPUTE_ENDED)
    (asserts! (> vote-stake u0) ERR_INSUFFICIENT_STAKE)
    (asserts! (is-none (map-get? dispute-votes { dispute-id: dispute-id, voter: tx-sender })) ERR_ALREADY_VOTED)
    
    (try! (stx-transfer? vote-stake tx-sender (as-contract tx-sender)))
    
    (map-set dispute-votes
      { dispute-id: dispute-id, voter: tx-sender }
      { vote: support, stake: vote-stake }
    )
    
    (map-set disputes
      { dispute-id: dispute-id }
      (merge dispute {
        votes-for: (if support (+ (get votes-for dispute) vote-stake) (get votes-for dispute)),
        votes-against: (if support (get votes-against dispute) (+ (get votes-against dispute) vote-stake))
      })
    )
    (ok true)
  )
)

(define-read-only (get-active-dispute (trademark-name (string-ascii 50)))
  (let ((current-height stacks-block-height))
    (if (match (map-get? disputes { dispute-id: u1 })
          dispute (and (is-eq (get trademark-name dispute) trademark-name)
                      (not (get resolved dispute))
                      (< current-height (get ends-at dispute)))
          false)
      (some u1)
      (if (match (map-get? disputes { dispute-id: u2 })
            dispute (and (is-eq (get trademark-name dispute) trademark-name)
                        (not (get resolved dispute))
                        (< current-height (get ends-at dispute)))
            false)
        (some u2)
        (if (match (map-get? disputes { dispute-id: u3 })
              dispute (and (is-eq (get trademark-name dispute) trademark-name)
                          (not (get resolved dispute))
                          (< current-height (get ends-at dispute)))
              false)
          (some u3)
          none))))
)



(define-map licenses
  { trademark-name: (string-ascii 50), licensee: principal }
  {
    licensor: principal,
    fee-per-period: uint,
    period-blocks: uint,
    granted-at: uint,
    expires-at: uint,
    auto-renew: bool,
    is-active: bool
  }
)

(define-map license-revenue
  { owner: principal }
  { total-earned: uint }
)

(define-data-var license-platform-fee uint u50000)

(define-public (create-license (trademark-name (string-ascii 50)) (licensee principal) 
                              (fee-per-period uint) (period-blocks uint) (auto-renew bool))
  (let (
    (trademark (unwrap! (map-get? trademarks { name: trademark-name }) ERR_TRADEMARK_NOT_FOUND))
    (current-height stacks-block-height)
    (expires-at (+ current-height period-blocks))
    (platform-fee (var-get license-platform-fee))
  )
    (asserts! (is-eq (get owner trademark) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active trademark) ERR_TRADEMARK_NOT_FOUND)
    (asserts! (not (is-eq tx-sender licensee)) ERR_SELF_LICENSE)
    (asserts! (is-none (map-get? licenses { trademark-name: trademark-name, licensee: licensee })) ERR_LICENSE_EXISTS)
    
    (try! (stx-transfer? fee-per-period licensee tx-sender))
    (try! (stx-transfer? platform-fee licensee CONTRACT_OWNER))
    
    (map-set licenses
      { trademark-name: trademark-name, licensee: licensee }
      {
        licensor: tx-sender,
        fee-per-period: fee-per-period,
        period-blocks: period-blocks,
        granted-at: current-height,
        expires-at: expires-at,
        auto-renew: auto-renew,
        is-active: true
      }
    )
    
    (map-set license-revenue
      { owner: tx-sender }
      { total-earned: (+ (get-license-revenue tx-sender) fee-per-period) }
    )
    
    (ok true)
  )
)

(define-public (renew-license (trademark-name (string-ascii 50)) (licensor principal))
  (let (
    (license (unwrap! (map-get? licenses { trademark-name: trademark-name, licensee: tx-sender }) ERR_LICENSE_NOT_FOUND))
    (current-height stacks-block-height)
    (new-expires-at (+ current-height (get period-blocks license)))
    (fee (get fee-per-period license))
  )
    (asserts! (is-eq (get licensor license) licensor) ERR_UNAUTHORIZED)
    (asserts! (get is-active license) ERR_LICENSE_NOT_FOUND)
    
    (try! (stx-transfer? fee tx-sender licensor))
    
    (map-set licenses
      { trademark-name: trademark-name, licensee: tx-sender }
      (merge license { expires-at: new-expires-at })
    )
    
    (map-set license-revenue
      { owner: licensor }
      { total-earned: (+ (get-license-revenue licensor) fee) }
    )
    
    (ok true)
  )
)

(define-public (terminate-license (trademark-name (string-ascii 50)) (licensee principal))
  (let (
    (license (unwrap! (map-get? licenses { trademark-name: trademark-name, licensee: licensee }) ERR_LICENSE_NOT_FOUND))
  )
    (asserts! (is-eq (get licensor license) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active license) ERR_LICENSE_NOT_FOUND)
    
    (map-set licenses
      { trademark-name: trademark-name, licensee: licensee }
      (merge license { is-active: false })
    )
    (ok true)
  )
)

(define-read-only (get-license (trademark-name (string-ascii 50)) (licensee principal))
  (map-get? licenses { trademark-name: trademark-name, licensee: licensee })
)

(define-read-only (is-licensed (trademark-name (string-ascii 50)) (licensee principal))
  (match (map-get? licenses { trademark-name: trademark-name, licensee: licensee })
    license (and (get is-active license) (< stacks-block-height (get expires-at license)))
    false
  )
)

(define-read-only (get-license-revenue (owner principal))
  (default-to u0 (get total-earned (map-get? license-revenue { owner: owner })))
)


(define-map transfer-escrows
  { trademark-name: (string-ascii 50) }
  {
    seller: principal,
    buyer: principal,
    price: uint,
    created-at: uint,
    expires-at: uint
  }
)

(define-data-var escrow-duration uint u144)

(define-public (create-transfer-offer (trademark-name (string-ascii 50)) (buyer principal) (price uint))
  (let (
    (trademark (unwrap! (map-get? trademarks { name: trademark-name }) ERR_TRADEMARK_NOT_FOUND))
    (current-height stacks-block-height)
    (expires-at (+ current-height (var-get escrow-duration)))
  )
    (asserts! (is-eq (get owner trademark) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active trademark) ERR_TRADEMARK_NOT_FOUND)
    (asserts! (> price u0) ERR_INVALID_PRICE)
    (asserts! (is-none (map-get? transfer-escrows { trademark-name: trademark-name })) ERR_ESCROW_EXISTS)
    
    (map-set transfer-escrows
      { trademark-name: trademark-name }
      {
        seller: tx-sender,
        buyer: buyer,
        price: price,
        created-at: current-height,
        expires-at: expires-at
      }
    )
    (ok true)
  )
)

(define-public (accept-transfer-offer (trademark-name (string-ascii 50)))
  (let (
    (escrow (unwrap! (map-get? transfer-escrows { trademark-name: trademark-name }) ERR_ESCROW_NOT_FOUND))
    (trademark (unwrap! (map-get? trademarks { name: trademark-name }) ERR_TRADEMARK_NOT_FOUND))
    (seller (get seller escrow))
    (price (get price escrow))
    (current-height stacks-block-height)
  )
    (asserts! (is-eq tx-sender (get buyer escrow)) ERR_NOT_BUYER)
    (asserts! (< current-height (get expires-at escrow)) ERR_DISPUTE_ENDED)
    (asserts! (is-eq (get owner trademark) seller) ERR_INVALID_OWNER)
    
    (try! (stx-transfer? price tx-sender seller))
    
    (map-set trademarks
      { name: trademark-name }
      (merge trademark { owner: tx-sender })
    )
    
    (map-set trademark-owners
      { owner: seller }
      { trademark-count: (- (get-owner-trademark-count seller) u1) }
    )
    
    (map-set trademark-owners
      { owner: tx-sender }
      { trademark-count: (+ (get-owner-trademark-count tx-sender) u1) }
    )
    
    (map-delete transfer-escrows { trademark-name: trademark-name })
    (ok true)
  )
)

(define-public (cancel-transfer-offer (trademark-name (string-ascii 50)))
  (let (
    (escrow (unwrap! (map-get? transfer-escrows { trademark-name: trademark-name }) ERR_ESCROW_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get seller escrow)) ERR_NOT_SELLER)
    (map-delete transfer-escrows { trademark-name: trademark-name })
    (ok true)
  )
)

(define-read-only (get-transfer-offer (trademark-name (string-ascii 50)))
  (map-get? transfer-escrows { trademark-name: trademark-name })
)

(define-read-only (is-transfer-offer-active (trademark-name (string-ascii 50)))
  (match (map-get? transfer-escrows { trademark-name: trademark-name })
    escrow (< stacks-block-height (get expires-at escrow))
    false
  )
)

(define-map portfolios
  { portfolio-id: uint }
  {
    owner: principal,
    name: (string-ascii 30),
    created-at: uint,
    trademark-count: uint
  }
)

(define-map portfolio-memberships
  { trademark-name: (string-ascii 50) }
  { portfolio-id: uint }
)

(define-data-var next-portfolio-id uint u1)
(define-data-var max-portfolio-size uint u50)

(define-public (create-portfolio (portfolio-name (string-ascii 30)) (trademark-names (list 20 (string-ascii 50))))
  (let (
    (portfolio-id (var-get next-portfolio-id))
    (current-height stacks-block-height)
    (trademark-count (len trademark-names))
  )
    (asserts! (> (len portfolio-name) u0) ERR_INVALID_NAME)
    (asserts! (> trademark-count u0) ERR_INVALID_NAME)
    (asserts! (<= trademark-count (var-get max-portfolio-size)) ERR_PORTFOLIO_LIMIT)
    (asserts! (fold check-trademark-ownership trademark-names true) ERR_UNAUTHORIZED)
    (asserts! (fold check-no-portfolio-membership trademark-names true) ERR_TRADEMARK_IN_PORTFOLIO)
    
    (map-set portfolios
      { portfolio-id: portfolio-id }
      {
        owner: tx-sender,
        name: portfolio-name,
        created-at: current-height,
        trademark-count: trademark-count
      }
    )
    
    (fold add-to-portfolio trademark-names portfolio-id)
    (var-set next-portfolio-id (+ portfolio-id u1))
    (ok portfolio-id)
  )
)

(define-public (transfer-portfolio (portfolio-id uint) (new-owner principal))
  (let (
    (portfolio (unwrap! (map-get? portfolios { portfolio-id: portfolio-id }) ERR_PORTFOLIO_NOT_FOUND))
  )
    (asserts! (is-eq (get owner portfolio) tx-sender) ERR_NOT_PORTFOLIO_OWNER)
    (map-set portfolios { portfolio-id: portfolio-id } (merge portfolio { owner: new-owner }))
    (ok true)
  )
)

(define-private (check-trademark-ownership (trademark-name (string-ascii 50)) (acc bool))
  (match (map-get? trademarks { name: trademark-name })
    trademark (and acc (is-eq (get owner trademark) tx-sender) (get is-active trademark))
    false
  )
)

(define-private (check-no-portfolio-membership (trademark-name (string-ascii 50)) (acc bool))
  (and acc (is-none (map-get? portfolio-memberships { trademark-name: trademark-name })))
)

(define-private (add-to-portfolio (trademark-name (string-ascii 50)) (portfolio-id uint))
  (begin
    (map-set portfolio-memberships { trademark-name: trademark-name } { portfolio-id: portfolio-id })
    portfolio-id
  )
)

(define-read-only (get-portfolio (portfolio-id uint))
  (map-get? portfolios { portfolio-id: portfolio-id })
)

(define-read-only (get-trademark-portfolio (trademark-name (string-ascii 50)))
  (map-get? portfolio-memberships { trademark-name: trademark-name })
)