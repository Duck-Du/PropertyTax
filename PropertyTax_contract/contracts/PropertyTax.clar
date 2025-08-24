
;; title: PropertyTax
;; version: 1.0.0
;; summary: A voting system smart contract for property tax assessment appeals
;; description: This contract allows property owners to submit appeals for their tax assessments
;;              and enables a decentralized voting mechanism for appeal decisions.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_APPEAL_NOT_FOUND (err u101))
(define-constant ERR_APPEAL_ALREADY_EXISTS (err u102))
(define-constant ERR_VOTING_CLOSED (err u103))
(define-constant ERR_ALREADY_VOTED (err u104))
(define-constant ERR_INVALID_PROPERTY_ID (err u105))
(define-constant ERR_INSUFFICIENT_STAKE (err u106))

;; Voting parameters
(define-constant VOTING_PERIOD u144) ;; ~24 hours in blocks (assuming 10 min block time)
(define-constant MIN_VOTER_STAKE u1000000) ;; 1 STX minimum to vote
(define-constant QUORUM_THRESHOLD u3) ;; Minimum 3 votes required

;; data vars
(define-data-var next-appeal-id uint u1)

;; data maps
;; Property information
(define-map Properties
  { property-id: uint }
  {
    owner: principal,
    assessed-value: uint,
    property-address: (string-ascii 256)
  }
)

;; Appeals tracking
(define-map Appeals
  { appeal-id: uint }
  {
    property-id: uint,
    appellant: principal,
    current-assessment: uint,
    proposed-assessment: uint,
    reason: (string-ascii 512),
    status: (string-ascii 20), ;; "pending", "approved", "rejected"
    created-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    total-votes: uint
  }
)

;; Track voter participation per appeal
(define-map Votes
  { appeal-id: uint, voter: principal }
  {
    vote: bool, ;; true = approve, false = reject
    stake: uint,
    voted-at: uint
  }
)

;; Authorized assessors who can register properties
(define-map Assessors
  { assessor: principal }
  { authorized: bool }
)

;; public functions

;; Initialize contract with owner as first assessor
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set Assessors { assessor: CONTRACT_OWNER } { authorized: true })
    (ok true)
  )
)

;; Add or remove authorized assessors (only contract owner)
(define-public (set-assessor (assessor principal) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set Assessors { assessor: assessor } { authorized: authorized })
    (ok true)
  )
)

;; Register a new property (only authorized assessors)
(define-public (register-property (property-id uint) (owner principal) 
                                 (assessed-value uint) (property-address (string-ascii 256)))
  (let ((assessor-data (map-get? Assessors { assessor: tx-sender })))
    (asserts! (and (is-some assessor-data) 
                   (get authorized (unwrap-panic assessor-data))) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? Properties { property-id: property-id })) ERR_APPEAL_ALREADY_EXISTS)
    (map-set Properties 
      { property-id: property-id }
      {
        owner: owner,
        assessed-value: assessed-value,
        property-address: property-address
      }
    )
    (ok property-id)
  )
)

;; Submit an appeal (only property owner)
(define-public (submit-appeal (property-id uint) (proposed-assessment uint) (reason (string-ascii 512)))
  (let (
    (property-data (unwrap! (map-get? Properties { property-id: property-id }) ERR_INVALID_PROPERTY_ID))
    (appeal-id (var-get next-appeal-id))
    (current-block block-height)
  )
    (asserts! (is-eq tx-sender (get owner property-data)) ERR_UNAUTHORIZED)
    (map-set Appeals
      { appeal-id: appeal-id }
      {
        property-id: property-id,
        appellant: tx-sender,
        current-assessment: (get assessed-value property-data),
        proposed-assessment: proposed-assessment,
        reason: reason,
        status: "pending",
        created-at: current-block,
        voting-ends-at: (+ current-block VOTING_PERIOD),
        votes-for: u0,
        votes-against: u0,
        total-votes: u0
      }
    )
    (var-set next-appeal-id (+ appeal-id u1))
    (ok appeal-id)
  )
)

;; Vote on an appeal (requires minimum stake)
(define-public (vote-on-appeal (appeal-id uint) (vote bool) (stake uint))
  (let (
    (appeal-data (unwrap! (map-get? Appeals { appeal-id: appeal-id }) ERR_APPEAL_NOT_FOUND))
    (current-block block-height)
  )
    (asserts! (>= stake MIN_VOTER_STAKE) ERR_INSUFFICIENT_STAKE)
    (asserts! (< current-block (get voting-ends-at appeal-data)) ERR_VOTING_CLOSED)
    (asserts! (is-none (map-get? Votes { appeal-id: appeal-id, voter: tx-sender })) ERR_ALREADY_VOTED)
    
    ;; Record the vote
    (map-set Votes
      { appeal-id: appeal-id, voter: tx-sender }
      {
        vote: vote,
        stake: stake,
        voted-at: current-block
      }
    )
    
    ;; Update appeal vote counts
    (map-set Appeals
      { appeal-id: appeal-id }
      (merge appeal-data
        {
          votes-for: (if vote 
                        (+ (get votes-for appeal-data) u1) 
                        (get votes-for appeal-data)),
          votes-against: (if vote 
                            (get votes-against appeal-data) 
                            (+ (get votes-against appeal-data) u1)),
          total-votes: (+ (get total-votes appeal-data) u1)
        }
      )
    )
    (ok true)
  )
)

;; Finalize an appeal (anyone can call after voting period ends)
(define-public (finalize-appeal (appeal-id uint))
  (let (
    (appeal-data (unwrap! (map-get? Appeals { appeal-id: appeal-id }) ERR_APPEAL_NOT_FOUND))
    (current-block block-height)
    (votes-for (get votes-for appeal-data))
    (votes-against (get votes-against appeal-data))
    (total-votes (get total-votes appeal-data))
  )
    (asserts! (>= current-block (get voting-ends-at appeal-data)) ERR_VOTING_CLOSED)
    (asserts! (is-eq (get status appeal-data) "pending") ERR_APPEAL_NOT_FOUND)
    
    ;; Determine result: need quorum and majority
    (let ((result (if (and (>= total-votes QUORUM_THRESHOLD) (> votes-for votes-against))
                     "approved"
                     "rejected")))
      
      ;; Update appeal status
      (map-set Appeals
        { appeal-id: appeal-id }
        (merge appeal-data { status: result })
      )
      
      ;; If approved, update property assessment
      (if (is-eq result "approved")
        (let ((property-data (unwrap-panic (map-get? Properties { property-id: (get property-id appeal-data) }))))
          (map-set Properties
            { property-id: (get property-id appeal-data) }
            (merge property-data { assessed-value: (get proposed-assessment appeal-data) })
          )
        )
        true
      )
      
      (ok result)
    )
  )
)

;; read only functions

;; Get property information
(define-read-only (get-property (property-id uint))
  (map-get? Properties { property-id: property-id })
)

;; Get appeal information
(define-read-only (get-appeal (appeal-id uint))
  (map-get? Appeals { appeal-id: appeal-id })
)

;; Get vote information
(define-read-only (get-vote (appeal-id uint) (voter principal))
  (map-get? Votes { appeal-id: appeal-id, voter: voter })
)

;; Check if address is authorized assessor
(define-read-only (is-assessor (assessor principal))
  (default-to false (get authorized (map-get? Assessors { assessor: assessor })))
)

;; Get current appeal ID counter
(define-read-only (get-next-appeal-id)
  (var-get next-appeal-id)
)

;; Check if voting is still active for an appeal
(define-read-only (is-voting-active (appeal-id uint))
  (match (map-get? Appeals { appeal-id: appeal-id })
    appeal-data (< block-height (get voting-ends-at appeal-data))
    false
  )
)

;; Get appeal results summary
(define-read-only (get-appeal-summary (appeal-id uint))
  (match (map-get? Appeals { appeal-id: appeal-id })
    appeal-data (some {
      status: (get status appeal-data),
      votes-for: (get votes-for appeal-data),
      votes-against: (get votes-against appeal-data),
      total-votes: (get total-votes appeal-data),
      quorum-met: (>= (get total-votes appeal-data) QUORUM_THRESHOLD)
    })
    none
  )
)

;; private functions

;; Helper function to check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT_OWNER)
)

