(define-constant ERR_DISPUTE_NOT_FOUND (err u300))
(define-constant ERR_DISPUTE_ALREADY_EXISTS (err u301))
(define-constant ERR_NOT_AUTHORIZED (err u302))
(define-constant ERR_DISPUTE_NOT_ACTIVE (err u303))
(define-constant ERR_COOLING_PERIOD_ACTIVE (err u304))
(define-constant ERR_INVALID_PERCENTAGE (err u305))
(define-constant ERR_JOB_NOT_SUBMITTED (err u306))

(define-data-var dispute-counter uint u0)
(define-data-var cooling-period-blocks uint u144)
(define-data-var arbitrator principal tx-sender)

(define-map job-disputes
  uint
  {
    job-id: uint,
    initiator: principal,
    reason: (string-ascii 300),
    status: (string-ascii 20),
    created-at: uint,
    resolved-at: (optional uint),
    worker-percentage: (optional uint)
  }
)

(define-public (initiate-dispute (job-id uint) (reason (string-ascii 300)))
  (let
    (
      (dispute-id (+ (var-get dispute-counter) u1))
      (job-data (unwrap! (contract-call? .Decentralized-Job-Board get-job job-id) ERR_DISPUTE_NOT_FOUND))
      (existing-dispute (get-job-dispute job-id))
    )
    (asserts! (is-none existing-dispute) ERR_DISPUTE_ALREADY_EXISTS)
    (asserts! (is-eq (get status job-data) "submitted") ERR_JOB_NOT_SUBMITTED)
    (asserts! (or 
      (is-eq tx-sender (get poster job-data))
      (is-eq (some tx-sender) (get assigned-worker job-data))
    ) ERR_NOT_AUTHORIZED)
    (map-set job-disputes dispute-id {
      job-id: job-id,
      initiator: tx-sender,
      reason: reason,
      status: "active",
      created-at: stacks-block-height,
      resolved-at: none,
      worker-percentage: none
    })
    (var-set dispute-counter dispute-id)
    (ok dispute-id)
  )
)

(define-public (resolve-dispute (dispute-id uint) (worker-percentage uint))
  (let
    (
      (dispute (unwrap! (map-get? job-disputes dispute-id) ERR_DISPUTE_NOT_FOUND))
      (job-data (unwrap! (contract-call? .Decentralized-Job-Board get-job (get job-id dispute)) ERR_DISPUTE_NOT_FOUND))
      (escrow-amount (unwrap! (contract-call? .Decentralized-Job-Board get-escrow-amount (get job-id dispute)) ERR_DISPUTE_NOT_FOUND))
      (worker (unwrap! (get assigned-worker job-data) ERR_NOT_AUTHORIZED))
      (worker-payment (/ (* escrow-amount worker-percentage) u100))
      (poster-refund (- escrow-amount worker-payment))
    )
    (asserts! (is-eq tx-sender (var-get arbitrator)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status dispute) "active") ERR_DISPUTE_NOT_ACTIVE)
    (asserts! (<= worker-percentage u100) ERR_INVALID_PERCENTAGE)
    (asserts! (>= (- stacks-block-height (get created-at dispute)) (var-get cooling-period-blocks)) ERR_COOLING_PERIOD_ACTIVE)
    (if (> worker-payment u0)
      (try! (as-contract (stx-transfer? worker-payment tx-sender worker)))
      true
    )
    (if (> poster-refund u0)
      (try! (as-contract (stx-transfer? poster-refund tx-sender (get poster job-data))))
      true
    )
    (map-set job-disputes dispute-id
      (merge dispute {
        status: "resolved",
        resolved-at: (some stacks-block-height),
        worker-percentage: (some worker-percentage)
      })
    )
    (ok true)
  )
)

(define-read-only (get-dispute (dispute-id uint))
  (map-get? job-disputes dispute-id)
)

(define-read-only (get-job-dispute (job-id uint))
  (fold check-job-dispute (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) none)
)

(define-read-only (check-job-dispute (dispute-id uint) (acc (optional uint)))
  (if (is-some acc)
    acc
    (let ((dispute (map-get? job-disputes dispute-id)))
      (if (and (is-some dispute) (is-eq (get job-id (unwrap-panic dispute)) (var-get dispute-counter)))
        (some dispute-id)
        none
      )
    )
  )
)

(define-read-only (get-dispute-count)
  (var-get dispute-counter)
)

(define-read-only (get-cooling-period)
  (var-get cooling-period-blocks)
)