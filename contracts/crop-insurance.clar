;; Crop Insurance Platform
;; Automated insurance payouts triggered by weather oracle data

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-policy-not-found (err u102))
(define-constant err-policy-already-claimed (err u103))
(define-constant err-policy-expired (err u104))
(define-constant err-policy-not-active (err u105))
(define-constant err-insufficient-pool-balance (err u106))
(define-constant err-invalid-coverage-amount (err u107))
(define-constant err-invalid-premium (err u108))
(define-constant err-invalid-dates (err u109))
(define-constant err-oracle-not-authorized (err u110))
(define-constant err-invalid-weather-data (err u111))
(define-constant err-policy-not-yet-started (err u112))
(define-constant err-threshold-not-met (err u113))
(define-constant err-invalid-location (err u114))

;; Minimum and maximum values
(define-constant min-coverage-period u30) ;; 30 days
(define-constant max-coverage-period u365) ;; 365 days
(define-constant min-coverage-amount u1000000) ;; 1 STX in micro-STX
(define-constant premium-rate u10) ;; 10% premium rate

;; Data Variables
(define-data-var policy-counter uint u0)
(define-data-var insurance-pool-balance uint u0)
(define-data-var total-policies-issued uint u0)
(define-data-var total-claims-paid uint u0)
(define-data-var weather-data-counter uint u0)

;; Data Maps

;; Policy structure
(define-map policies
  { policy-id: uint }
  {
    farmer: principal,
    location: (string-ascii 100),
    coverage-amount: uint,
    premium-paid: uint,
    start-date: uint,
    end-date: uint,
    min-rainfall-threshold: uint,
    max-temperature-threshold: uint,
    min-temperature-threshold: uint,
    status: (string-ascii 20),
    created-at: uint,
    claimed-at: (optional uint)
  }
)

;; Weather data structure
(define-map weather-records
  { data-id: uint }
  {
    location: (string-ascii 100),
    timestamp: uint,
    rainfall: uint,
    temperature: uint,
    humidity: uint,
    oracle: principal,
    recorded-at: uint
  }
)

;; Claim records
(define-map claims
  { claim-id: uint }
  {
    policy-id: uint,
    farmer: principal,
    payout-amount: uint,
    claim-reason: (string-ascii 200),
    weather-data-id: uint,
    processed-at: uint
  }
)

;; Oracle authorization
(define-map authorized-oracles
  { oracle: principal }
  { authorized: bool, authorized-at: uint }
)

;; Policy location index for weather matching
(define-map location-policies
  { location: (string-ascii 100), policy-id: uint }
  { active: bool }
)

;; Farmer policies index
(define-map farmer-policy-count
  { farmer: principal }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-policy (policy-id uint))
  (map-get? policies { policy-id: policy-id })
)

(define-read-only (get-weather-record (data-id uint))
  (map-get? weather-records { data-id: data-id })
)

(define-read-only (get-claim (claim-id uint))
  (map-get? claims { claim-id: claim-id })
)

(define-read-only (is-oracle-authorized (oracle principal))
  (match (map-get? authorized-oracles { oracle: oracle })
    oracle-data (get authorized oracle-data)
    false
  )
)

(define-read-only (get-pool-balance)
  (var-get insurance-pool-balance)
)

(define-read-only (get-total-policies)
  (var-get total-policies-issued)
)

(define-read-only (get-total-claims-paid)
  (var-get total-claims-paid)
)

(define-read-only (get-policy-counter)
  (var-get policy-counter)
)

(define-read-only (get-weather-data-counter)
  (var-get weather-data-counter)
)

(define-read-only (calculate-premium (coverage-amount uint))
  (/ (* coverage-amount premium-rate) u100)
)

(define-read-only (get-farmer-policy-count (farmer principal))
  (default-to u0 (get count (map-get? farmer-policy-count { farmer: farmer })))
)

(define-read-only (is-policy-active (policy-id uint) (current-time uint))
  (match (get-policy policy-id)
    policy-data
      (and
        (is-eq (get status policy-data) "active")
        (>= current-time (get start-date policy-data))
        (<= current-time (get end-date policy-data))
      )
    false
  )
)

;; Private functions

(define-private (increment-policy-counter)
  (let ((current (var-get policy-counter)))
    (var-set policy-counter (+ current u1))
    current
  )
)

(define-private (increment-weather-counter)
  (let ((current (var-get weather-data-counter)))
    (var-set weather-data-counter (+ current u1))
    current
  )
)

(define-private (add-to-pool (amount uint))
  (begin
    (var-set insurance-pool-balance (+ (var-get insurance-pool-balance) amount))
    true
  )
)

(define-private (deduct-from-pool (amount uint))
  (let ((current-balance (var-get insurance-pool-balance)))
    (if (>= current-balance amount)
      (begin
        (var-set insurance-pool-balance (- current-balance amount))
        (ok true)
      )
      err-insufficient-pool-balance
    )
  )
)

(define-private (validate-coverage-period (start-date uint) (end-date uint))
  (let ((period (- end-date start-date)))
    (and
      (> end-date start-date)
      (>= period min-coverage-period)
      (<= period max-coverage-period)
    )
  )
)

(define-private (check-weather-threshold (policy-data (tuple (farmer principal) (location (string-ascii 100)) (coverage-amount uint) (premium-paid uint) (start-date uint) (end-date uint) (min-rainfall-threshold uint) (max-temperature-threshold uint) (min-temperature-threshold uint) (status (string-ascii 20)) (created-at uint) (claimed-at (optional uint)))) (weather-data (tuple (location (string-ascii 100)) (timestamp uint) (rainfall uint) (temperature uint) (humidity uint) (oracle principal) (recorded-at uint))))
  (or
    (< (get rainfall weather-data) (get min-rainfall-threshold policy-data))
    (> (get temperature weather-data) (get max-temperature-threshold policy-data))
    (< (get temperature weather-data) (get min-temperature-threshold policy-data))
  )
)

;; Public functions

;; Authorize oracle (owner only)
(define-public (authorize-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-oracles
      { oracle: oracle }
      { authorized: true, authorized-at: burn-block-height }
    ))
  )
)

;; Revoke oracle authorization (owner only)
(define-public (revoke-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-oracles
      { oracle: oracle }
      { authorized: false, authorized-at: burn-block-height }
    ))
  )
)

;; Create insurance policy
(define-public (create-policy
  (location (string-ascii 100))
  (coverage-amount uint)
  (start-date uint)
  (end-date uint)
  (min-rainfall-threshold uint)
  (max-temperature-threshold uint)
  (min-temperature-threshold uint)
)
  (let
    (
      (policy-id (increment-policy-counter))
      (premium (calculate-premium coverage-amount))
      (farmer tx-sender)
      (current-count (get-farmer-policy-count farmer))
    )
    ;; Validations
    (asserts! (>= coverage-amount min-coverage-amount) err-invalid-coverage-amount)
    (asserts! (validate-coverage-period start-date end-date) err-invalid-dates)
    (asserts! (> (len location) u0) err-invalid-location)
    (asserts! (> min-rainfall-threshold u0) err-invalid-weather-data)
    (asserts! (> max-temperature-threshold min-temperature-threshold) err-invalid-weather-data)

    ;; Transfer premium to contract
    (try! (stx-transfer? premium farmer (as-contract tx-sender)))

    ;; Add premium to pool
    (add-to-pool premium)

    ;; Create policy record
    (map-set policies
      { policy-id: policy-id }
      {
        farmer: farmer,
        location: location,
        coverage-amount: coverage-amount,
        premium-paid: premium,
        start-date: start-date,
        end-date: end-date,
        min-rainfall-threshold: min-rainfall-threshold,
        max-temperature-threshold: max-temperature-threshold,
        min-temperature-threshold: min-temperature-threshold,
        status: "active",
        created-at: burn-block-height,
        claimed-at: none
      }
    )

    ;; Update location index
    (map-set location-policies
      { location: location, policy-id: policy-id }
      { active: true }
    )

    ;; Update farmer policy count
    (map-set farmer-policy-count
      { farmer: farmer }
      { count: (+ current-count u1) }
    )

    ;; Increment total policies
    (var-set total-policies-issued (+ (var-get total-policies-issued) u1))

    (ok policy-id)
  )
)

;; Submit weather data (oracle only)
(define-public (submit-weather-data
  (location (string-ascii 100))
  (timestamp uint)
  (rainfall uint)
  (temperature uint)
  (humidity uint)
)
  (let
    (
      (data-id (increment-weather-counter))
      (oracle tx-sender)
    )
    ;; Verify oracle authorization
    (asserts! (is-oracle-authorized oracle) err-oracle-not-authorized)
    (asserts! (> (len location) u0) err-invalid-location)
    (asserts! (> timestamp u0) err-invalid-weather-data)

    ;; Store weather data
    (map-set weather-records
      { data-id: data-id }
      {
        location: location,
        timestamp: timestamp,
        rainfall: rainfall,
        temperature: temperature,
        humidity: humidity,
        oracle: oracle,
        recorded-at: burn-block-height
      }
    )

    (ok data-id)
  )
)

;; Process claim based on weather data
(define-public (process-claim (policy-id uint) (weather-data-id uint))
  (let
    (
      (policy-data (unwrap! (get-policy policy-id) err-policy-not-found))
      (weather-data (unwrap! (get-weather-record weather-data-id) err-invalid-weather-data))
      (claim-id (var-get total-claims-paid))
    )
    ;; Validations
    (asserts! (is-eq (get status policy-data) "active") err-policy-already-claimed)
    (asserts! (>= burn-block-height (get start-date policy-data)) err-policy-not-yet-started)
    (asserts! (<= burn-block-height (get end-date policy-data)) err-policy-expired)
    (asserts! (is-eq (get location policy-data) (get location weather-data)) err-invalid-location)
    (asserts! (>= (get timestamp weather-data) (get start-date policy-data)) err-invalid-weather-data)
    (asserts! (<= (get timestamp weather-data) (get end-date policy-data)) err-invalid-weather-data)
    
    ;; Check if weather thresholds are breached
    (asserts! (check-weather-threshold policy-data weather-data) err-threshold-not-met)

    ;; Deduct from pool
    (try! (deduct-from-pool (get coverage-amount policy-data)))

    ;; Transfer payout to farmer
    (try! (as-contract (stx-transfer? (get coverage-amount policy-data) tx-sender (get farmer policy-data))))

    ;; Update policy status
    (map-set policies
      { policy-id: policy-id }
      (merge policy-data {
        status: "claimed",
        claimed-at: (some burn-block-height)
      })
    )

    ;; Record claim
    (map-set claims
      { claim-id: claim-id }
      {
        policy-id: policy-id,
        farmer: (get farmer policy-data),
        payout-amount: (get coverage-amount policy-data),
        claim-reason: "Weather threshold breached - automatic payout",
        weather-data-id: weather-data-id,
        processed-at: burn-block-height
      }
    )

    ;; Update location index
    (map-set location-policies
      { location: (get location policy-data), policy-id: policy-id }
      { active: false }
    )

    ;; Increment claims counter
    (var-set total-claims-paid (+ claim-id u1))

    (ok claim-id)
  )
)

;; Expire policy (callable by anyone after end date)
(define-public (expire-policy (policy-id uint))
  (let
    (
      (policy-data (unwrap! (get-policy policy-id) err-policy-not-found))
    )
    (asserts! (is-eq (get status policy-data) "active") err-policy-not-active)
    (asserts! (> burn-block-height (get end-date policy-data)) err-policy-not-active)

    ;; Update policy status
    (map-set policies
      { policy-id: policy-id }
      (merge policy-data { status: "expired" })
    )

    ;; Update location index
    (map-set location-policies
      { location: (get location policy-data), policy-id: policy-id }
      { active: false }
    )

    (ok true)
  )
)

;; Fund insurance pool (anyone can contribute)
(define-public (fund-pool (amount uint))
  (begin
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (add-to-pool amount)
    (ok true)
  )
)

;; Withdraw from pool (owner only, for emergency)
(define-public (emergency-withdraw (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (deduct-from-pool amount))
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (ok true)
  )
)

;; title: crop-insurance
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

