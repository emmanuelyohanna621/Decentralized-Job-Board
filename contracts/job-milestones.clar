(define-constant ERR_MILESTONE_NOT_FOUND (err u200))
(define-constant ERR_MILESTONE_ALREADY_PAID (err u201))
(define-constant ERR_MILESTONE_NOT_SUBMITTED (err u202))
(define-constant ERR_INVALID_MILESTONE_AMOUNT (err u203))
(define-constant ERR_JOB_NOT_FOUND (err u204))
(define-constant ERR_NOT_JOB_POSTER (err u205))
(define-constant ERR_NOT_ASSIGNED_WORKER (err u206))

(define-data-var milestone-counter uint u0)

(define-map job-milestones
  { job-id: uint, milestone-id: uint }
  {
    description: (string-ascii 200),
    amount: uint,
    status: (string-ascii 20),
    created-at: uint,
    submitted-at: (optional uint),
    approved-at: (optional uint)
  }
)

(define-map milestone-escrow
  { job-id: uint, milestone-id: uint }
  uint
)

(define-public (create-milestone (job-id uint) (description (string-ascii 200)) (amount uint))
  (let
    (
      (milestone-id (+ (var-get milestone-counter) u1))
      (job-data (unwrap! (contract-call? .Decentralized-Job-Board get-job job-id) ERR_JOB_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get poster job-data)) ERR_NOT_JOB_POSTER)
    (asserts! (> amount u0) ERR_INVALID_MILESTONE_AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set job-milestones { job-id: job-id, milestone-id: milestone-id } {
      description: description,
      amount: amount,
      status: "pending",
      created-at: stacks-block-height,
      submitted-at: none,
      approved-at: none
    })
    (map-set milestone-escrow { job-id: job-id, milestone-id: milestone-id } amount)
    (var-set milestone-counter milestone-id)
    (ok milestone-id)
  )
)

(define-public (submit-milestone (job-id uint) (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? job-milestones { job-id: job-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
      (job-data (unwrap! (contract-call? .Decentralized-Job-Board get-job job-id) ERR_JOB_NOT_FOUND))
    )
    (asserts! (is-eq (some tx-sender) (get assigned-worker job-data)) ERR_NOT_ASSIGNED_WORKER)
    (asserts! (is-eq (get status milestone) "pending") ERR_MILESTONE_ALREADY_PAID)
    (map-set job-milestones { job-id: job-id, milestone-id: milestone-id }
      (merge milestone { 
        status: "submitted",
        submitted-at: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

(define-public (approve-milestone (job-id uint) (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? job-milestones { job-id: job-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
      (job-data (unwrap! (contract-call? .Decentralized-Job-Board get-job job-id) ERR_JOB_NOT_FOUND))
      (escrow-amount (unwrap! (map-get? milestone-escrow { job-id: job-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
      (worker (unwrap! (get assigned-worker job-data) ERR_NOT_ASSIGNED_WORKER))
    )
    (asserts! (is-eq tx-sender (get poster job-data)) ERR_NOT_JOB_POSTER)
    (asserts! (is-eq (get status milestone) "submitted") ERR_MILESTONE_NOT_SUBMITTED)
    (try! (as-contract (stx-transfer? escrow-amount tx-sender worker)))
    (map-set job-milestones { job-id: job-id, milestone-id: milestone-id }
      (merge milestone { 
        status: "approved",
        approved-at: (some stacks-block-height)
      })
    )
    (map-delete milestone-escrow { job-id: job-id, milestone-id: milestone-id })
    (ok true)
  )
)

(define-read-only (get-milestone (job-id uint) (milestone-id uint))
  (map-get? job-milestones { job-id: job-id, milestone-id: milestone-id })
)

(define-read-only (get-milestone-escrow (job-id uint) (milestone-id uint))
  (map-get? milestone-escrow { job-id: job-id, milestone-id: milestone-id })
)

(define-read-only (get-milestone-count)
  (var-get milestone-counter)
)
