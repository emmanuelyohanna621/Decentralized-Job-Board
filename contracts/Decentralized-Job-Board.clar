(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_JOB_NOT_FOUND (err u101))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u102))
(define-constant ERR_JOB_ALREADY_ASSIGNED (err u103))
(define-constant ERR_JOB_NOT_ASSIGNED (err u104))
(define-constant ERR_NOT_JOB_POSTER (err u105))
(define-constant ERR_NOT_ASSIGNED_WORKER (err u106))
(define-constant ERR_JOB_ALREADY_COMPLETED (err u107))
(define-constant ERR_JOB_NOT_COMPLETED (err u108))
(define-constant ERR_INVALID_STATUS (err u109))

(define-data-var job-counter uint u0)
(define-data-var platform-fee-percentage uint u5)

(define-map jobs
  uint
  {
    poster: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    bounty: uint,
    status: (string-ascii 20),
    assigned-worker: (optional principal),
    created-at: uint,
    completed-at: (optional uint)
  }
)

(define-map job-applications
  { job-id: uint, applicant: principal }
  {
    message: (string-ascii 200),
    applied-at: uint
  }
)

(define-map user-profiles
  principal
  {
    username: (string-ascii 50),
    reputation: uint,
    jobs-completed: uint,
    jobs-posted: uint
  }
)

(define-map escrow-funds
  uint
  uint
)

(define-public (create-profile (username (string-ascii 50)))
  (begin
    (map-set user-profiles tx-sender {
      username: username,
      reputation: u0,
      jobs-completed: u0,
      jobs-posted: u0
    })
    (ok true)
  )
)

(define-public (post-job (title (string-ascii 100)) (description (string-ascii 500)) (bounty uint))
  (let
    (
      (job-id (+ (var-get job-counter) u1))
      (current-profile (default-to 
        { username: "", reputation: u0, jobs-completed: u0, jobs-posted: u0 }
        (map-get? user-profiles tx-sender)
      ))
    )
    (try! (stx-transfer? bounty tx-sender (as-contract tx-sender)))
    (map-set jobs job-id {
      poster: tx-sender,
      title: title,
      description: description,
      bounty: bounty,
      status: "open",
      assigned-worker: none,
      created-at: stacks-block-height,
      completed-at: none
    })
    (map-set escrow-funds job-id bounty)
    (map-set user-profiles tx-sender 
      (merge current-profile { jobs-posted: (+ (get jobs-posted current-profile) u1) })
    )
    (var-set job-counter job-id)
    (ok job-id)
  )
)

(define-public (apply-for-job (job-id uint) (message (string-ascii 200)))
  (let
    (
      (job (unwrap! (map-get? jobs job-id) ERR_JOB_NOT_FOUND))
    )
    (asserts! (is-eq (get status job) "open") ERR_INVALID_STATUS)
    (map-set job-applications { job-id: job-id, applicant: tx-sender } {
      message: message,
      applied-at: stacks-block-height
    })
    (ok true)
  )
)

(define-public (assign-job (job-id uint) (worker principal))
  (let
    (
      (job (unwrap! (map-get? jobs job-id) ERR_JOB_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get poster job)) ERR_NOT_JOB_POSTER)
    (asserts! (is-eq (get status job) "open") ERR_JOB_ALREADY_ASSIGNED)
    (map-set jobs job-id 
      (merge job { 
        status: "assigned", 
        assigned-worker: (some worker) 
      })
    )
    (ok true)
  )
)

(define-public (submit-work (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs job-id) ERR_JOB_NOT_FOUND))
    )
    (asserts! (is-eq (some tx-sender) (get assigned-worker job)) ERR_NOT_ASSIGNED_WORKER)
    (asserts! (is-eq (get status job) "assigned") ERR_INVALID_STATUS)
    (map-set jobs job-id 
      (merge job { status: "submitted" })
    )
    (ok true)
  )
)

(define-public (approve-work (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs job-id) ERR_JOB_NOT_FOUND))
      (bounty (unwrap! (map-get? escrow-funds job-id) ERR_JOB_NOT_FOUND))
      (worker (unwrap! (get assigned-worker job) ERR_JOB_NOT_ASSIGNED))
      (platform-fee (/ (* bounty (var-get platform-fee-percentage)) u100))
      (worker-payment (- bounty platform-fee))
      (poster-profile (default-to 
        { username: "", reputation: u0, jobs-completed: u0, jobs-posted: u0 }
        (map-get? user-profiles (get poster job))
      ))
      (worker-profile (default-to 
        { username: "", reputation: u0, jobs-completed: u0, jobs-posted: u0 }
        (map-get? user-profiles worker)
      ))
    )
    (asserts! (is-eq tx-sender (get poster job)) ERR_NOT_JOB_POSTER)
    (asserts! (is-eq (get status job) "submitted") ERR_JOB_NOT_COMPLETED)
    (try! (as-contract (stx-transfer? worker-payment tx-sender worker)))
    (try! (as-contract (stx-transfer? platform-fee tx-sender CONTRACT_OWNER)))
    (map-set jobs job-id 
      (merge job { 
        status: "completed",
        completed-at: (some stacks-block-height)
      })
    )
    (map-delete escrow-funds job-id)
    (map-set user-profiles (get poster job)
      (merge poster-profile { reputation: (+ (get reputation poster-profile) u1) })
    )
    (map-set user-profiles worker
      (merge worker-profile { 
        reputation: (+ (get reputation worker-profile) u5),
        jobs-completed: (+ (get jobs-completed worker-profile) u1)
      })
    )
    (ok true)
  )
)

(define-public (reject-work (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs job-id) ERR_JOB_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get poster job)) ERR_NOT_JOB_POSTER)
    (asserts! (is-eq (get status job) "submitted") ERR_JOB_NOT_COMPLETED)
    (map-set jobs job-id 
      (merge job { 
        status: "assigned",
        assigned-worker: none
      })
    )
    (ok true)
  )
)

(define-public (cancel-job (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs job-id) ERR_JOB_NOT_FOUND))
      (bounty (unwrap! (map-get? escrow-funds job-id) ERR_JOB_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get poster job)) ERR_NOT_JOB_POSTER)
    (asserts! (or (is-eq (get status job) "open") (is-eq (get status job) "assigned")) ERR_INVALID_STATUS)
    (try! (as-contract (stx-transfer? bounty tx-sender (get poster job))))
    (map-set jobs job-id 
      (merge job { status: "cancelled" })
    )
    (map-delete escrow-funds job-id)
    (ok true)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

(define-read-only (get-job (job-id uint))
  (map-get? jobs job-id)
)

(define-read-only (get-job-application (job-id uint) (applicant principal))
  (map-get? job-applications { job-id: job-id, applicant: applicant })
)

(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles user)
)

(define-read-only (get-job-count)
  (var-get job-counter)
)

(define-read-only (get-platform-fee)
  (var-get platform-fee-percentage)
)

(define-read-only (get-escrow-amount (job-id uint))
  (map-get? escrow-funds job-id)
)

