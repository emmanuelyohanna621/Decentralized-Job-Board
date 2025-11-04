(define-constant ERR_PORTFOLIO_NOT_FOUND (err u600))
(define-constant ERR_PORTFOLIO_ALREADY_EXISTS (err u601))
(define-constant ERR_NOT_JOB_POSTER (err u602))
(define-constant ERR_JOB_NOT_COMPLETED (err u603))
(define-constant ERR_NOT_ASSIGNED_WORKER (err u604))
(define-constant ERR_INVALID_TAG_COUNT (err u605))

(define-map portfolio-entries
  uint
  {
    worker: principal,
    job-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 400),
    tags: (list 5 (string-ascii 20)),
    verified-by: principal,
    bounty-earned: uint,
    created-at: uint
  }
)

(define-map worker-portfolio-ids
  { worker: principal, index: uint }
  uint
)

(define-map worker-portfolio-count
  principal
  uint
)

(define-public (create-portfolio-entry (job-id uint) (description (string-ascii 400)) (tags (list 5 (string-ascii 20))))
  (let
    (
      (job-data (unwrap! (contract-call? .Decentralized-Job-Board get-job job-id) ERR_JOB_NOT_COMPLETED))
      (worker (unwrap! (get assigned-worker job-data) ERR_NOT_ASSIGNED_WORKER))
      (existing-entry (map-get? portfolio-entries job-id))
      (portfolio-count (default-to u0 (map-get? worker-portfolio-count worker)))
    )
    (asserts! (is-eq (get status job-data) "completed") ERR_JOB_NOT_COMPLETED)
    (asserts! (is-eq tx-sender worker) ERR_NOT_ASSIGNED_WORKER)
    (asserts! (is-none existing-entry) ERR_PORTFOLIO_ALREADY_EXISTS)
    (asserts! (and (>= (len tags) u1) (<= (len tags) u5)) ERR_INVALID_TAG_COUNT)
    (map-set portfolio-entries job-id {
      worker: worker,
      job-id: job-id,
      title: (get title job-data),
      description: description,
      tags: tags,
      verified-by: (get poster job-data),
      bounty-earned: (get bounty job-data),
      created-at: stacks-block-height
    })
    (map-set worker-portfolio-ids { worker: worker, index: portfolio-count } job-id)
    (map-set worker-portfolio-count worker (+ portfolio-count u1))
    (ok true)
  )
)

(define-read-only (get-portfolio-entry (job-id uint))
  (map-get? portfolio-entries job-id)
)

(define-read-only (get-worker-entry-by-index (worker principal) (index uint))
  (match (map-get? worker-portfolio-ids { worker: worker, index: index })
    job-id (map-get? portfolio-entries job-id)
    none
  )
)

(define-read-only (get-worker-portfolio-size (worker principal))
  (default-to u0 (map-get? worker-portfolio-count worker))
)
