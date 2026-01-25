(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-bid-exists (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-deadline-passed (err u106))
(define-constant err-contract-closed (err u107))
(define-constant err-dispute-exists (err u108))
(define-constant err-dispute-active (err u109))
(define-constant err-not-arbitrator (err u110))
(define-constant err-insufficient-deposit (err u111))

(define-data-var next-contract-id uint u1)
(define-data-var next-bid-id uint u1)
(define-data-var next-milestone-id uint u1)
(define-data-var next-dispute-id uint u1)

(define-map contracts
  uint
  {
    title: (string-ascii 256),
    description: (string-ascii 1024),
    budget: uint,
    deadline: uint,
    creator: principal,
    status: (string-ascii 20),
    winning-bid: (optional uint),
    contractor: (optional principal)
  }
)

(define-map bids
  uint
  {
    contract-id: uint,
    bidder: principal,
    amount: uint,
    proposal: (string-ascii 512),
    timestamp: uint,
    status: (string-ascii 20)
  }
)

(define-map milestones
  uint
  {
    contract-id: uint,
    description: (string-ascii 256),
    amount: uint,
    status: (string-ascii 20),
    completed-at: (optional uint)
  }
)

(define-map contractor-ratings
  principal
  {
    total-rating: uint,
    rating-count: uint,
    completed-contracts: uint
  }
)

(define-map contract-payments
  uint
  {
    total-paid: uint,
    remaining: uint
  }
)

(define-map disputes
  uint
  {
    contract-id: uint,
    plaintiff: principal,
    defendant: principal,
    reason: (string-ascii 512),
    status: (string-ascii 20),
    arbitrator: (optional principal),
    resolution: (optional (string-ascii 512)),
    created-at: uint,
    resolved-at: (optional uint)
  }
)

(define-map bid-deposits
  uint
  {
    bidder: principal,
    amount: uint,
    refunded: bool
  }
)

(define-map contract-blacklists
  { contract-id: uint, bidder: principal }
  bool
)

(define-public (create-contract (title (string-ascii 256)) (description (string-ascii 1024)) (budget uint) (deadline uint))
  (let ((contract-id (var-get next-contract-id)))
    (map-set contracts
      contract-id
      {
        title: title,
        description: description,
        budget: budget,
        deadline: deadline,
        creator: tx-sender,
        status: "open",
        winning-bid: none,
        contractor: none
      }
    )
    (map-set contract-payments
      contract-id
      {
        total-paid: u0,
        remaining: budget
      }
    )
    (var-set next-contract-id (+ contract-id u1))
    (ok contract-id)
  )
)

(define-public (submit-bid (contract-id uint) (amount uint) (proposal (string-ascii 512)))
  (let (
    (contract-data (unwrap! (map-get? contracts contract-id) err-not-found))
    (bid-id (var-get next-bid-id))
    (deposit-amount (/ amount u10))
  )
    (asserts! (is-eq (get status contract-data) "open") err-contract-closed)
    (asserts! (< stacks-block-height (get deadline contract-data)) err-deadline-passed)
    (asserts! (>= amount u1) err-insufficient-funds)
    (asserts! (is-none (map-get? contract-blacklists { contract-id: contract-id, bidder: tx-sender })) err-unauthorized)
    (try! (stx-transfer? deposit-amount tx-sender (as-contract tx-sender)))
    (map-set bids
      bid-id
      {
        contract-id: contract-id,
        bidder: tx-sender,
        amount: amount,
        proposal: proposal,
        timestamp: stacks-block-height,
        status: "submitted"
      }
    )
    (map-set bid-deposits
      bid-id
      {
        bidder: tx-sender,
        amount: deposit-amount,
        refunded: false
      }
    )
    (var-set next-bid-id (+ bid-id u1))
    (ok bid-id)
  )
)

(define-public (withdraw-bid (bid-id uint))
  (let (
    (bid-data (unwrap! (map-get? bids bid-id) err-not-found))
    (deposit-data (unwrap! (map-get? bid-deposits bid-id) err-not-found))
  )
    (asserts! (is-eq (get bidder bid-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status bid-data) "submitted") err-invalid-status)
    (asserts! (is-eq (get refunded deposit-data) false) err-invalid-status)
    (try! (as-contract (stx-transfer? (get amount deposit-data) tx-sender tx-sender)))
    (map-set bids bid-id (merge bid-data { status: "withdrawn" }))
    (map-set bid-deposits bid-id (merge deposit-data { refunded: true }))
    (ok true)
  )
)

(define-public (accept-bid (contract-id uint) (bid-id uint))
  (let (
    (contract-data (unwrap! (map-get? contracts contract-id) err-not-found))
    (bid-data (unwrap! (map-get? bids bid-id) err-not-found))
    (deposit-data (unwrap! (map-get? bid-deposits bid-id) err-not-found))
  )
    (asserts! (is-eq (get creator contract-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status contract-data) "open") err-invalid-status)
    (asserts! (is-eq (get contract-id bid-data) contract-id) err-not-found)
    (try! (as-contract (stx-transfer? (get amount deposit-data) tx-sender (get bidder bid-data))))
    (map-set contracts
      contract-id
      (merge contract-data {
        status: "awarded",
        winning-bid: (some bid-id),
        contractor: (some (get bidder bid-data))
      })
    )
    (map-set bids
      bid-id
      (merge bid-data { status: "accepted" })
    )
    (map-set bid-deposits bid-id (merge deposit-data { refunded: true }))
    (ok true)
  )
)

(define-public (create-milestone (contract-id uint) (description (string-ascii 256)) (amount uint))
  (let (
    (contract-data (unwrap! (map-get? contracts contract-id) err-not-found))
    (milestone-id (var-get next-milestone-id))
  )
    (asserts! (is-eq (get creator contract-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status contract-data) "awarded") err-invalid-status)
    (map-set milestones
      milestone-id
      {
        contract-id: contract-id,
        description: description,
        amount: amount,
        status: "pending",
        completed-at: none
      }
    )
    (var-set next-milestone-id (+ milestone-id u1))
    (ok milestone-id)
  )
)

(define-public (complete-milestone (milestone-id uint))
  (let (
    (milestone-data (unwrap! (map-get? milestones milestone-id) err-not-found))
    (contract-data (unwrap! (map-get? contracts (get contract-id milestone-data)) err-not-found))
    (payment-data (unwrap! (map-get? contract-payments (get contract-id milestone-data)) err-not-found))
  )
    (asserts! (is-some (get contractor contract-data)) err-unauthorized)
    (asserts! (is-eq (unwrap-panic (get contractor contract-data)) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status milestone-data) "pending") err-invalid-status)
    (asserts! (>= (get remaining payment-data) (get amount milestone-data)) err-insufficient-funds)
    (map-set milestones
      milestone-id
      (merge milestone-data {
        status: "completed",
        completed-at: (some stacks-block-height)
      })
    )
    (map-set contract-payments
      (get contract-id milestone-data)
      {
        total-paid: (+ (get total-paid payment-data) (get amount milestone-data)),
        remaining: (- (get remaining payment-data) (get amount milestone-data))
      }
    )
    (ok true)
  )
)

(define-public (rate-contractor (contract-id uint) (rating uint))
  (let (
    (contract-data (unwrap! (map-get? contracts contract-id) err-not-found))
    (contractor (unwrap! (get contractor contract-data) err-not-found))
    (current-rating (default-to { total-rating: u0, rating-count: u0, completed-contracts: u0 } 
                     (map-get? contractor-ratings contractor)))
  )
    (asserts! (is-eq (get creator contract-data) tx-sender) err-unauthorized)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-status)
    (map-set contractor-ratings
      contractor
      {
        total-rating: (+ (get total-rating current-rating) rating),
        rating-count: (+ (get rating-count current-rating) u1),
        completed-contracts: (+ (get completed-contracts current-rating) u1)
      }
    )
    (ok true)
  )
)

(define-public (raise-dispute (contract-id uint) (defendant principal) (reason (string-ascii 512)))
  (let (
    (contract-data (unwrap! (map-get? contracts contract-id) err-not-found))
    (dispute-id (var-get next-dispute-id))
  )
    (asserts! (or (is-eq (get creator contract-data) tx-sender) 
                  (is-eq (get contractor contract-data) (some tx-sender))) err-unauthorized)
    (asserts! (not (is-eq tx-sender defendant)) err-unauthorized)
    (map-set disputes
      dispute-id
      {
        contract-id: contract-id,
        plaintiff: tx-sender,
        defendant: defendant,
        reason: reason,
        status: "open",
        arbitrator: none,
        resolution: none,
        created-at: stacks-block-height,
        resolved-at: none
      }
    )
    (var-set next-dispute-id (+ dispute-id u1))
    (ok dispute-id)
  )
)

(define-public (assign-arbitrator (dispute-id uint) (arbitrator principal))
  (let ((dispute-data (unwrap! (map-get? disputes dispute-id) err-not-found)))
    (asserts! (is-eq contract-owner tx-sender) err-owner-only)
    (asserts! (is-eq (get status dispute-data) "open") err-invalid-status)
    (map-set disputes
      dispute-id
      (merge dispute-data {
        status: "arbitration",
        arbitrator: (some arbitrator)
      })
    )
    (ok true)
  )
)

(define-public (resolve-dispute (dispute-id uint) (resolution (string-ascii 512)) (winner principal))
  (let (
    (dispute-data (unwrap! (map-get? disputes dispute-id) err-not-found))
    (arbitrator (unwrap! (get arbitrator dispute-data) err-not-found))
  )
    (asserts! (is-eq arbitrator tx-sender) err-not-arbitrator)
    (asserts! (is-eq (get status dispute-data) "arbitration") err-invalid-status)
    (asserts! (or (is-eq winner (get plaintiff dispute-data)) 
                  (is-eq winner (get defendant dispute-data))) err-unauthorized)
    (map-set disputes
      dispute-id
      (merge dispute-data {
        status: "resolved",
        resolution: (some resolution),
        resolved-at: (some stacks-block-height)
      })
    )
    (ok winner)
  )
)

(define-read-only (get-contract (contract-id uint))
  (map-get? contracts contract-id)
)

(define-read-only (get-bid (bid-id uint))
  (map-get? bids bid-id)
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones milestone-id)
)

(define-read-only (get-contractor-rating (contractor principal))
  (let ((rating-data (map-get? contractor-ratings contractor)))
    (if (is-some rating-data)
      (let ((data (unwrap-panic rating-data)))
        (if (> (get rating-count data) u0)
          (some (/ (get total-rating data) (get rating-count data)))
          none
        )
      )
      none
    )
  )
)

(define-read-only (get-contract-bids (contract-id uint))
  (ok contract-id)
)

(define-read-only (get-contract-payment-status (contract-id uint))
  (map-get? contract-payments contract-id)
)

(define-read-only (get-contractor-stats (contractor principal))
  (map-get? contractor-ratings contractor)
)

(define-read-only (get-next-contract-id)
  (var-get next-contract-id)
)

(define-read-only (get-next-bid-id)
  (var-get next-bid-id)
)

(define-read-only (get-next-milestone-id)
  (var-get next-milestone-id)
)

(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes dispute-id)
)

(define-read-only (get-next-dispute-id)
  (var-get next-dispute-id)
)

(define-read-only (get-bid-deposit (bid-id uint))
  (map-get? bid-deposits bid-id)
)

(define-public (cancel-contract (contract-id uint))
  (let (
    (contract-data (unwrap! (map-get? contracts contract-id) err-not-found))
    (next-bid-id-var (var-get next-bid-id))
  )
    (asserts! (is-eq (get creator contract-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status contract-data) "open") err-invalid-status)
    (map-set contracts contract-id (merge contract-data { status: "cancelled" }))
    (ok true)
  )
)

(define-public (add-to-blacklist (contract-id uint) (bidder principal))
  (let ((contract-data (unwrap! (map-get? contracts contract-id) err-not-found)))
    (asserts! (is-eq (get creator contract-data) tx-sender) err-unauthorized)
    (map-set contract-blacklists { contract-id: contract-id, bidder: bidder } true)
    (ok true)
  )
)

(define-public (remove-from-blacklist (contract-id uint) (bidder principal))
  (let ((contract-data (unwrap! (map-get? contracts contract-id) err-not-found)))
    (asserts! (is-eq (get creator contract-data) tx-sender) err-unauthorized)
    (map-delete contract-blacklists { contract-id: contract-id, bidder: bidder })
    (ok true)
  )
)
