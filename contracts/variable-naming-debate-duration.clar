;; Variable Naming Debate Duration Contract
;; Tracks time spent debating trivial naming conventions and code style decisions
;; Quantifies the bikeshedding phenomenon in software development teams

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-duration (err u101))
(define-constant err-debate-not-found (err u102))
(define-constant err-invalid-threshold (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-team-not-found (err u105))

;; Warning threshold in minutes (default: 30 minutes)
(define-data-var warning-threshold uint u30)

;; Maximum acceptable duration for trivial debates (default: 60 minutes)
(define-data-var max-trivial-duration uint u60)

;; Counter for debate sessions
(define-data-var debate-counter uint u0)

;; Data Variables
(define-map debate-sessions
  { session-id: uint }
  {
    team-id: principal,
    topic: (string-ascii 256),
    duration-minutes: uint,
    is-critical: bool,
    participant-count: uint,
    timestamp: uint,
    debate-type: (string-ascii 50)
  }
)

;; Team statistics tracking
(define-map team-stats
  { team-id: principal }
  {
    total-debates: uint,
    total-duration: uint,
    trivial-debates: uint,
    trivial-duration: uint,
    warning-count: uint,
    last-debate-time: uint
  }
)

;; Debate type categorization
(define-map debate-types
  { type-name: (string-ascii 50) }
  {
    total-count: uint,
    total-duration: uint,
    is-active: bool
  }
)

;; Authorized reviewers who can flag debates
(define-map authorized-reviewers
  { reviewer: principal }
  { is-authorized: bool }
)

;; Private Functions

;; Calculate waste score based on duration and threshold
(define-private (calculate-waste-score-internal (duration uint))
  (let
    (
      (threshold (var-get warning-threshold))
      (max-duration (var-get max-trivial-duration))
    )
    (if (> duration max-duration)
      u100  ;; Maximum waste score
      (if (> duration threshold)
        (/ (* (- duration threshold) u100) (- max-duration threshold))
        u0  ;; No waste if below threshold
      )
    )
  )
)

;; Update team statistics
(define-private (update-team-statistics
  (team principal)
  (duration uint)
  (is-trivial bool)
  (current-time uint)
)
  (let
    (
      (existing-stats (default-to
        {
          total-debates: u0,
          total-duration: u0,
          trivial-debates: u0,
          trivial-duration: u0,
          warning-count: u0,
          last-debate-time: u0
        }
        (map-get? team-stats { team-id: team })
      ))
      (new-warning-count
        (if (> duration (var-get warning-threshold))
          (+ (get warning-count existing-stats) u1)
          (get warning-count existing-stats)
        )
      )
    )
    (map-set team-stats
      { team-id: team }
      {
        total-debates: (+ (get total-debates existing-stats) u1),
        total-duration: (+ (get total-duration existing-stats) duration),
        trivial-debates: (if is-trivial
          (+ (get trivial-debates existing-stats) u1)
          (get trivial-debates existing-stats)
        ),
        trivial-duration: (if is-trivial
          (+ (get trivial-duration existing-stats) duration)
          (get trivial-duration existing-stats)
        ),
        warning-count: new-warning-count,
        last-debate-time: current-time
      }
    )
  )
)

;; Update debate type statistics
(define-private (update-debate-type-stats (debate-type (string-ascii 50)) (duration uint))
  (let
    (
      (existing-type (default-to
        { total-count: u0, total-duration: u0, is-active: true }
        (map-get? debate-types { type-name: debate-type })
      ))
    )
    (map-set debate-types
      { type-name: debate-type }
      {
        total-count: (+ (get total-count existing-type) u1),
        total-duration: (+ (get total-duration existing-type) duration),
        is-active: true
      }
    )
  )
)

;; Public Functions

;; Record a debate session
(define-public (record-debate
  (topic (string-ascii 256))
  (duration uint)
  (participants uint)
  (is-critical bool)
  (debate-type (string-ascii 50))
)
  (let
    (
      (session-id (+ (var-get debate-counter) u1))
      (current-time stacks-block-height)
    )
    (asserts! (> duration u0) err-invalid-duration)
    (asserts! (> participants u0) err-invalid-duration)
    
    ;; Store debate session
    (map-set debate-sessions
      { session-id: session-id }
      {
        team-id: tx-sender,
        topic: topic,
        duration-minutes: duration,
        is-critical: is-critical,
        participant-count: participants,
        timestamp: current-time,
        debate-type: debate-type
      }
    )
    
    ;; Update statistics
    (update-team-statistics tx-sender duration (not is-critical) current-time)
    (update-debate-type-stats debate-type duration)
    
    ;; Increment counter
    (var-set debate-counter session-id)
    
    (ok session-id)
  )
)

;; Get debate session details
(define-read-only (get-debate-session (session-id uint))
  (map-get? debate-sessions { session-id: session-id })
)

;; Get team statistics
(define-read-only (get-team-stats (team principal))
  (map-get? team-stats { team-id: team })
)

;; Calculate waste score for a team
(define-read-only (calculate-team-waste-score (team principal))
  (let
    (
      (stats (unwrap! (map-get? team-stats { team-id: team }) err-team-not-found))
      (trivial-duration (get trivial-duration stats))
      (total-debates (get trivial-debates stats))
    )
    (if (is-eq total-debates u0)
      (ok u0)
      (ok (calculate-waste-score-internal (/ trivial-duration total-debates)))
    )
  )
)

;; Get debate type statistics
(define-read-only (get-debate-type-stats (debate-type (string-ascii 50)))
  (map-get? debate-types { type-name: debate-type })
)

;; Check if team has exceeded warning threshold
(define-read-only (has-exceeded-threshold (team principal))
  (let
    (
      (stats (unwrap! (map-get? team-stats { team-id: team }) err-team-not-found))
    )
    (ok (>= (get warning-count stats) u1))
  )
)

;; Get current warning threshold
(define-read-only (get-warning-threshold)
  (ok (var-get warning-threshold))
)

;; Get current maximum duration
(define-read-only (get-max-duration)
  (ok (var-get max-trivial-duration))
)

;; Get total debate count
(define-read-only (get-total-debates)
  (ok (var-get debate-counter))
)

;; Calculate efficiency ratio (critical time vs trivial time)
(define-read-only (get-efficiency-ratio (team principal))
  (let
    (
      (stats (unwrap! (map-get? team-stats { team-id: team }) err-team-not-found))
      (total-duration (get total-duration stats))
      (trivial-duration (get trivial-duration stats))
      (critical-duration (- total-duration trivial-duration))
    )
    (if (is-eq trivial-duration u0)
      (ok u0)
      (if (is-eq critical-duration u0)
        (ok u10000)  ;; Very high ratio if only trivial debates
        (ok (/ (* trivial-duration u100) critical-duration))
      )
    )
  )
)

;; Admin Functions

;; Set warning threshold (owner only)
(define-public (set-warning-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-threshold u0) err-invalid-threshold)
    (var-set warning-threshold new-threshold)
    (ok true)
  )
)

;; Set maximum duration (owner only)
(define-public (set-max-duration (new-max uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-max (var-get warning-threshold)) err-invalid-threshold)
    (var-set max-trivial-duration new-max)
    (ok true)
  )
)

;; Authorize a reviewer
(define-public (authorize-reviewer (reviewer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-reviewers { reviewer: reviewer } { is-authorized: true })
    (ok true)
  )
)

;; Revoke reviewer authorization
(define-public (revoke-reviewer (reviewer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-reviewers { reviewer: reviewer } { is-authorized: false })
    (ok true)
  )
)

;; Check if reviewer is authorized
(define-read-only (is-authorized-reviewer (reviewer principal))
  (default-to
    false
    (get is-authorized (map-get? authorized-reviewers { reviewer: reviewer }))
  )
)

;; title: variable-naming-debate-duration
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

