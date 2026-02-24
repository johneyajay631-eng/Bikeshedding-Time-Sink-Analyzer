;; Critical Decision Avoidance Ratio Contract
;; Measures ratio of time spent on trivial matters vs critical architectural decisions
;; Identifies teams avoiding important technical choices

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-session (err u201))
(define-constant err-session-not-found (err u202))
(define-constant err-team-not-found (err u203))
(define-constant err-insufficient-data (err u204))
(define-constant err-invalid-threshold (err u205))

;; Healthy ratio thresholds (multiplied by 100 for precision)
;; Healthy max: 50% (u50 = 0.5 ratio)
(define-data-var healthy-ratio-max uint u50)

;; Critical threshold: 200% (u200 = 2.0 ratio)
(define-data-var critical-threshold uint u200)

;; Session counter
(define-data-var session-counter uint u0)

;; Reward pool for balanced teams
(define-data-var reward-pool uint u0)

;; Data Maps

;; Decision session records
(define-map decision-sessions
  { session-id: uint }
  {
    team-id: principal,
    topic: (string-ascii 256),
    duration-minutes: uint,
    is-critical: bool,
    decision-category: (string-ascii 50),
    timestamp: uint,
    impact-level: uint  ;; 1-10 scale
  }
)

;; Team health metrics
(define-map team-health
  { team-id: principal }
  {
    total-sessions: uint,
    total-critical-time: uint,
    total-trivial-time: uint,
    critical-session-count: uint,
    trivial-session-count: uint,
    current-ratio: uint,  ;; Multiplied by 100
    health-score: uint,   ;; 0-100 scale
    last-update: uint,
    reward-balance: uint
  }
)

;; Decision categories tracking
(define-map decision-categories
  { category: (string-ascii 50) }
  {
    total-sessions: uint,
    total-duration: uint,
    average-duration: uint,
    is-critical-category: bool
  }
)

;; Team rewards tracking
(define-map team-rewards
  { team-id: principal }
  {
    total-earned: uint,
    last-reward-time: uint,
    reward-multiplier: uint
  }
)

;; Historical trend data (per month)
(define-map monthly-trends
  { team-id: principal, month: uint }
  {
    avg-ratio: uint,
    session-count: uint,
    health-score: uint
  }
)

;; Private Functions

;; Calculate avoidance ratio (trivial / critical)
(define-private (calculate-ratio-internal (trivial-time uint) (critical-time uint))
  (if (is-eq critical-time u0)
    u10000  ;; Maximum ratio if no critical time
    (if (is-eq trivial-time u0)
      u0
      (/ (* trivial-time u100) critical-time)
    )
  )
)

;; Calculate health score (0-100)
(define-private (calculate-health-score-internal (ratio uint))
  (let
    (
      (healthy-max (var-get healthy-ratio-max))
      (critical-max (var-get critical-threshold))
    )
    (if (<= ratio healthy-max)
      u100  ;; Perfect health
      (if (>= ratio critical-max)
        u0   ;; Critical health
        ;; Linear interpolation between healthy and critical
        (- u100 (/ (* (- ratio healthy-max) u100) (- critical-max healthy-max)))
      )
    )
  )
)

;; Update team health metrics
(define-private (update-team-health-metrics
  (team principal)
  (duration uint)
  (is-critical bool)
  (current-time uint)
)
  (let
    (
      (existing-health (default-to
        {
          total-sessions: u0,
          total-critical-time: u0,
          total-trivial-time: u0,
          critical-session-count: u0,
          trivial-session-count: u0,
          current-ratio: u0,
          health-score: u100,
          last-update: u0,
          reward-balance: u0
        }
        (map-get? team-health { team-id: team })
      ))
      (new-critical-time (if is-critical
        (+ (get total-critical-time existing-health) duration)
        (get total-critical-time existing-health)
      ))
      (new-trivial-time (if is-critical
        (get total-trivial-time existing-health)
        (+ (get total-trivial-time existing-health) duration)
      ))
      (new-ratio (calculate-ratio-internal new-trivial-time new-critical-time))
      (new-health-score (calculate-health-score-internal new-ratio))
    )
    (map-set team-health
      { team-id: team }
      {
        total-sessions: (+ (get total-sessions existing-health) u1),
        total-critical-time: new-critical-time,
        total-trivial-time: new-trivial-time,
        critical-session-count: (if is-critical
          (+ (get critical-session-count existing-health) u1)
          (get critical-session-count existing-health)
        ),
        trivial-session-count: (if is-critical
          (get trivial-session-count existing-health)
          (+ (get trivial-session-count existing-health) u1)
        ),
        current-ratio: new-ratio,
        health-score: new-health-score,
        last-update: current-time,
        reward-balance: (get reward-balance existing-health)
      }
    )
  )
)

;; Update category statistics
(define-private (update-category-stats
  (category (string-ascii 50))
  (duration uint)
  (is-critical bool)
)
  (let
    (
      (existing-cat (default-to
        {
          total-sessions: u0,
          total-duration: u0,
          average-duration: u0,
          is-critical-category: is-critical
        }
        (map-get? decision-categories { category: category })
      ))
      (new-total-sessions (+ (get total-sessions existing-cat) u1))
      (new-total-duration (+ (get total-duration existing-cat) duration))
    )
    (map-set decision-categories
      { category: category }
      {
        total-sessions: new-total-sessions,
        total-duration: new-total-duration,
        average-duration: (/ new-total-duration new-total-sessions),
        is-critical-category: is-critical
      }
    )
  )
)

;; Public Functions

;; Log a decision-making session
(define-public (log-decision-session
  (topic (string-ascii 256))
  (duration uint)
  (is-critical bool)
  (category (string-ascii 50))
  (impact uint)
)
  (let
    (
      (session-id (+ (var-get session-counter) u1))
      (current-time stacks-block-height)
    )
    (asserts! (> duration u0) err-invalid-session)
    (asserts! (and (>= impact u1) (<= impact u10)) err-invalid-session)
    
    ;; Store session
    (map-set decision-sessions
      { session-id: session-id }
      {
        team-id: tx-sender,
        topic: topic,
        duration-minutes: duration,
        is-critical: is-critical,
        decision-category: category,
        timestamp: current-time,
        impact-level: impact
      }
    )
    
    ;; Update metrics
    (update-team-health-metrics tx-sender duration is-critical current-time)
    (update-category-stats category duration is-critical)
    
    ;; Increment counter
    (var-set session-counter session-id)
    
    (ok session-id)
  )
)

;; Get decision session details
(define-read-only (get-decision-session (session-id uint))
  (map-get? decision-sessions { session-id: session-id })
)

;; Get team health metrics
(define-read-only (get-team-health-metrics (team principal))
  (map-get? team-health { team-id: team })
)

;; Calculate current avoidance ratio for a team
(define-read-only (calculate-avoidance-ratio (team principal))
  (let
    (
      (health (unwrap! (map-get? team-health { team-id: team }) err-team-not-found))
    )
    (ok (get current-ratio health))
  )
)

;; Get team health score
(define-read-only (get-team-health-score (team principal))
  (let
    (
      (health (unwrap! (map-get? team-health { team-id: team }) err-team-not-found))
    )
    (ok (get health-score health))
  )
)

;; Check if team has unhealthy ratio
(define-read-only (has-unhealthy-ratio (team principal))
  (let
    (
      (health (unwrap! (map-get? team-health { team-id: team }) err-team-not-found))
      (ratio (get current-ratio health))
    )
    (ok (>= ratio (var-get critical-threshold)))
  )
)

;; Get category statistics
(define-read-only (get-category-stats (category (string-ascii 50)))
  (map-get? decision-categories { category: category })
)

;; Get total session count
(define-read-only (get-total-sessions)
  (ok (var-get session-counter))
)

;; Get healthy ratio threshold
(define-read-only (get-healthy-ratio-max)
  (ok (var-get healthy-ratio-max))
)

;; Get critical ratio threshold
(define-read-only (get-critical-threshold)
  (ok (var-get critical-threshold))
)

;; Calculate reward amount for balanced team
(define-read-only (calculate-reward-amount (team principal))
  (let
    (
      (health (unwrap! (map-get? team-health { team-id: team }) err-team-not-found))
      (health-score (get health-score health))
      (session-count (get total-sessions health))
    )
    (if (>= health-score u80)
      (ok (* health-score session-count))  ;; Reward based on health and activity
      (ok u0)
    )
  )
)

;; Get team reward information
(define-read-only (get-team-rewards (team principal))
  (map-get? team-rewards { team-id: team })
)

;; Admin Functions

;; Set healthy ratio threshold
(define-public (set-healthy-ratio-max (new-max uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-max u0) err-invalid-threshold)
    (asserts! (< new-max (var-get critical-threshold)) err-invalid-threshold)
    (var-set healthy-ratio-max new-max)
    (ok true)
  )
)

;; Set critical threshold
(define-public (set-critical-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-threshold (var-get healthy-ratio-max)) err-invalid-threshold)
    (var-set critical-threshold new-threshold)
    (ok true)
  )
)

;; Add funds to reward pool
(define-public (add-to-reward-pool (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set reward-pool (+ (var-get reward-pool) amount))
    (ok true)
  )
)

;; Distribute rewards to balanced teams
(define-public (reward-balanced-teams (team principal))
  (let
    (
      (reward-amount-result (calculate-reward-amount team))
      (reward-amount (unwrap! reward-amount-result err-insufficient-data))
      (existing-rewards (default-to
        { total-earned: u0, last-reward-time: u0, reward-multiplier: u100 }
        (map-get? team-rewards { team-id: team })
      ))
      (current-pool (var-get reward-pool))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= current-pool reward-amount) err-insufficient-data)
    (asserts! (> reward-amount u0) err-insufficient-data)
    
    ;; Update reward pool
    (var-set reward-pool (- current-pool reward-amount))
    
    ;; Update team rewards
    (map-set team-rewards
      { team-id: team }
      {
        total-earned: (+ (get total-earned existing-rewards) reward-amount),
        last-reward-time: stacks-block-height,
        reward-multiplier: (get reward-multiplier existing-rewards)
      }
    )
    
    (ok reward-amount)
  )
)

;; Get current reward pool balance
(define-read-only (get-reward-pool-balance)
  (ok (var-get reward-pool))
)

;; title: critical-decision-avoidance-ratio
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

