(define-constant ERR_SKILL_NOT_FOUND (err u400))
(define-constant ERR_SKILL_ALREADY_REGISTERED (err u401))
(define-constant ERR_NOT_AUTHORIZED (err u402))
(define-constant ERR_INVALID_SKILL_CATEGORY (err u403))
(define-constant ERR_CANNOT_ENDORSE_SELF (err u404))
(define-constant ERR_JOB_NOT_COMPLETED (err u405))
(define-constant ERR_ALREADY_ENDORSED (err u406))

(define-data-var skill-categories (list 10 (string-ascii 20)) 
  (list "web3" "frontend" "backend" "design" "mobile" "devops" "marketing" "writing" "data" "ai"))

(define-map worker-skills
  { worker: principal, skill: (string-ascii 20) }
  {
    registered-at: uint,
    endorsements: uint,
    last-job-id: (optional uint)
  }
)

(define-map skill-endorsements
  { endorser: principal, worker: principal, skill: (string-ascii 20) }
  {
    job-id: uint,
    endorsed-at: uint
  }
)

(define-public (register-skill (skill (string-ascii 20)))
  (let
    (
      (existing-skill (map-get? worker-skills { worker: tx-sender, skill: skill }))
    )
    (asserts! (is-none existing-skill) ERR_SKILL_ALREADY_REGISTERED)
    (asserts! (is-some (index-of (var-get skill-categories) skill)) ERR_INVALID_SKILL_CATEGORY)
    (map-set worker-skills { worker: tx-sender, skill: skill } {
      registered-at: stacks-block-height,
      endorsements: u0,
      last-job-id: none
    })
    (ok true)
  )
)

(define-public (endorse-skill (worker principal) (skill (string-ascii 20)) (job-id uint))
  (let
    (
      (worker-skill (unwrap! (map-get? worker-skills { worker: worker, skill: skill }) ERR_SKILL_NOT_FOUND))
      (job-data (unwrap! (contract-call? .Decentralized-Job-Board get-job job-id) ERR_JOB_NOT_COMPLETED))
      (existing-endorsement (map-get? skill-endorsements { endorser: tx-sender, worker: worker, skill: skill }))
    )
    (asserts! (not (is-eq tx-sender worker)) ERR_CANNOT_ENDORSE_SELF)
    (asserts! (is-eq tx-sender (get poster job-data)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (some worker) (get assigned-worker job-data)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status job-data) "completed") ERR_JOB_NOT_COMPLETED)
    (asserts! (is-none existing-endorsement) ERR_ALREADY_ENDORSED)
    (map-set skill-endorsements { endorser: tx-sender, worker: worker, skill: skill } {
      job-id: job-id,
      endorsed-at: stacks-block-height
    })
    (map-set worker-skills { worker: worker, skill: skill }
      (merge worker-skill { 
        endorsements: (+ (get endorsements worker-skill) u1),
        last-job-id: (some job-id)
      })
    )
    (ok true)
  )
)

(define-read-only (get-worker-skill (worker principal) (skill (string-ascii 20)))
  (map-get? worker-skills { worker: worker, skill: skill })
)

(define-read-only (get-endorsement (endorser principal) (worker principal) (skill (string-ascii 20)))
  (map-get? skill-endorsements { endorser: endorser, worker: worker, skill: skill })
)

(define-read-only (get-skill-categories)
  (var-get skill-categories)
)

(define-read-only (has-skill (worker principal) (skill (string-ascii 20)))
  (is-some (map-get? worker-skills { worker: worker, skill: skill }))
)
