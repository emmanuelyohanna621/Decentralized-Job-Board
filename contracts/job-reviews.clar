(define-constant ERR_REVIEW_NOT_FOUND (err u500))
(define-constant ERR_REVIEW_ALREADY_EXISTS (err u501))
(define-constant ERR_NOT_JOB_POSTER (err u502))
(define-constant ERR_JOB_NOT_COMPLETED (err u503))
(define-constant ERR_INVALID_RATING (err u504))
(define-constant ERR_CANNOT_REVIEW_SELF (err u505))

(define-map worker-reviews
  { job-id: uint }
  {
    worker: principal,
    reviewer: principal,
    rating: uint,
    review-text: (string-ascii 300),
    reviewed-at: uint
  }
)

(define-map worker-rating-stats
  principal
  {
    total-reviews: uint,
    total-rating-sum: uint,
    five-star: uint,
    four-star: uint,
    three-star: uint,
    two-star: uint,
    one-star: uint
  }
)

(define-public (leave-review (job-id uint) (rating uint) (review-text (string-ascii 300)))
  (let
    (
      (job-data (unwrap! (contract-call? .Decentralized-Job-Board get-job job-id) ERR_JOB_NOT_COMPLETED))
      (worker (unwrap! (get assigned-worker job-data) ERR_JOB_NOT_COMPLETED))
      (existing-review (map-get? worker-reviews { job-id: job-id }))
      (worker-stats (default-to 
        { total-reviews: u0, total-rating-sum: u0, five-star: u0, four-star: u0, three-star: u0, two-star: u0, one-star: u0 }
        (map-get? worker-rating-stats worker)
      ))
    )
    (asserts! (is-eq tx-sender (get poster job-data)) ERR_NOT_JOB_POSTER)
    (asserts! (not (is-eq tx-sender worker)) ERR_CANNOT_REVIEW_SELF)
    (asserts! (is-eq (get status job-data) "completed") ERR_JOB_NOT_COMPLETED)
    (asserts! (is-none existing-review) ERR_REVIEW_ALREADY_EXISTS)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_RATING)
    (map-set worker-reviews { job-id: job-id } {
      worker: worker,
      reviewer: tx-sender,
      rating: rating,
      review-text: review-text,
      reviewed-at: stacks-block-height
    })
    (map-set worker-rating-stats worker
      (merge worker-stats {
        total-reviews: (+ (get total-reviews worker-stats) u1),
        total-rating-sum: (+ (get total-rating-sum worker-stats) rating),
        five-star: (if (is-eq rating u5) (+ (get five-star worker-stats) u1) (get five-star worker-stats)),
        four-star: (if (is-eq rating u4) (+ (get four-star worker-stats) u1) (get four-star worker-stats)),
        three-star: (if (is-eq rating u3) (+ (get three-star worker-stats) u1) (get three-star worker-stats)),
        two-star: (if (is-eq rating u2) (+ (get two-star worker-stats) u1) (get two-star worker-stats)),
        one-star: (if (is-eq rating u1) (+ (get one-star worker-stats) u1) (get one-star worker-stats))
      })
    )
    (ok true)
  )
)

(define-read-only (get-review (job-id uint))
  (map-get? worker-reviews { job-id: job-id })
)

(define-read-only (get-worker-stats (worker principal))
  (map-get? worker-rating-stats worker)
)

(define-read-only (get-average-rating (worker principal))
  (match (map-get? worker-rating-stats worker)
    stats (if (> (get total-reviews stats) u0)
      (some (/ (* (get total-rating-sum stats) u100) (get total-reviews stats)))
      none
    )
    none
  )
)