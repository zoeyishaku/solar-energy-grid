;; Solar Energy Grid - Peer-to-peer energy sharing smart contract
;; Enables neighborhoods to share excess solar energy and settle in STX

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-energy (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-listing-not-found (err u106))
(define-constant err-not-producer (err u107))
(define-constant err-invalid-price (err u108))
(define-constant err-listing-inactive (err u109))
(define-constant err-self-purchase (err u110))
(define-constant err-transfer-failed (err u111))

;; Minimum values for validation
(define-constant min-solar-capacity u100) ;; 100 watt-hours minimum
(define-constant min-energy-amount u10)   ;; 10 watt-hours minimum
(define-constant min-price-per-kwh u1000) ;; minimum 1000 micro-STX per kWh

;; Data Variables
(define-data-var total-energy-traded uint u0)
(define-data-var total-transactions uint u0)
(define-data-var total-producers uint u0)
(define-data-var total-consumers uint u0)
(define-data-var next-listing-id uint u1)
(define-data-var next-transaction-id uint u1)

;; Data Maps

;; Producer registry with solar panel details
(define-map producers
  principal
  {
    solar-capacity: uint,           ;; in watt-hours
    available-energy: uint,         ;; current available energy in watt-hours
    price-per-kwh: uint,            ;; price in micro-STX
    total-produced: uint,           ;; lifetime production
    total-sold: uint,               ;; lifetime sales
    registration-block: uint,       ;; block height at registration
    is-active: bool
  }
)

;; Consumer registry
(define-map consumers
  principal
  {
    total-purchased: uint,          ;; lifetime purchases in watt-hours
    total-spent: uint,              ;; lifetime spending in micro-STX
    purchase-count: uint,           ;; number of purchases
    registration-block: uint
  }
)

;; Energy listings marketplace
(define-map energy-listings
  uint  ;; listing-id
  {
    producer: principal,
    energy-amount: uint,            ;; in watt-hours
    price-per-kwh: uint,            ;; in micro-STX
    listed-block: uint,
    is-active: bool
  }
)

;; Transaction history
(define-map transactions
  uint  ;; transaction-id
  {
    buyer: principal,
    seller: principal,
    energy-amount: uint,            ;; in watt-hours
    total-price: uint,              ;; in micro-STX
    transaction-block: uint
  }
)

;; Producer's active listings
(define-map producer-listings
  principal
  (list 50 uint)  ;; list of listing IDs
)

;; Consumer's purchase history
(define-map consumer-purchases
  principal
  (list 100 uint)  ;; list of transaction IDs
)

;; Read-only functions

(define-read-only (get-producer-info (producer principal))
  (ok (map-get? producers producer))
)

(define-read-only (get-consumer-info (consumer principal))
  (ok (map-get? consumers consumer))
)

(define-read-only (get-listing (listing-id uint))
  (ok (map-get? energy-listings listing-id))
)

(define-read-only (get-transaction (transaction-id uint))
  (ok (map-get? transactions transaction-id))
)

(define-read-only (get-grid-statistics)
  (ok {
    total-energy-traded: (var-get total-energy-traded),
    total-transactions: (var-get total-transactions),
    total-producers: (var-get total-producers),
    total-consumers: (var-get total-consumers),
    current-block: stacks-block-height
  })
)

(define-read-only (is-registered-producer (address principal))
  (is-some (map-get? producers address))
)

(define-read-only (is-registered-consumer (address principal))
  (is-some (map-get? consumers address))
)

(define-read-only (get-producer-listings (producer principal))
  (ok (default-to (list) (map-get? producer-listings producer)))
)

(define-read-only (get-consumer-purchases (consumer principal))
  (ok (default-to (list) (map-get? consumer-purchases consumer)))
)

(define-read-only (calculate-energy-cost (energy-amount uint) (price-per-kwh uint))
  (ok (/ (* energy-amount price-per-kwh) u1000))
)

;; Private functions

(define-private (add-listing-to-producer (producer principal) (listing-id uint))
  (let
    (
      (current-listings (default-to (list) (map-get? producer-listings producer)))
    )
    (map-set producer-listings producer (unwrap-panic (as-max-len? (append current-listings listing-id) u50)))
  )
)

(define-private (add-purchase-to-consumer (consumer principal) (transaction-id uint))
  (let
    (
      (current-purchases (default-to (list) (map-get? consumer-purchases consumer)))
    )
    (map-set consumer-purchases consumer (unwrap-panic (as-max-len? (append current-purchases transaction-id) u100)))
  )
)

;; Public functions

;; Register as an energy producer
(define-public (register-producer (solar-capacity uint) (initial-price uint))
  (let
    (
      (caller tx-sender)
    )
    ;; Validation
    (asserts! (is-none (map-get? producers caller)) err-already-registered)
    (asserts! (>= solar-capacity min-solar-capacity) err-invalid-amount)
    (asserts! (>= initial-price min-price-per-kwh) err-invalid-price)
    
    ;; Register producer
    (map-set producers caller {
      solar-capacity: solar-capacity,
      available-energy: u0,
      price-per-kwh: initial-price,
      total-produced: u0,
      total-sold: u0,
      registration-block: stacks-block-height,
      is-active: true
    })
    
    ;; Update statistics
    (var-set total-producers (+ (var-get total-producers) u1))
    
    (ok true)
  )
)

;; List energy for sale
(define-public (list-energy (energy-amount uint))
  (let
    (
      (caller tx-sender)
      (producer-data (unwrap! (map-get? producers caller) err-not-registered))
      (listing-id (var-get next-listing-id))
      (price (get price-per-kwh producer-data))
    )
    ;; Validation
    (asserts! (get is-active producer-data) err-not-registered)
    (asserts! (>= energy-amount min-energy-amount) err-invalid-amount)
    
    ;; Create listing
    (map-set energy-listings listing-id {
      producer: caller,
      energy-amount: energy-amount,
      price-per-kwh: price,
      listed-block: stacks-block-height,
      is-active: true
    })
    
    ;; Update producer data
    (map-set producers caller (merge producer-data {
      available-energy: (+ (get available-energy producer-data) energy-amount),
      total-produced: (+ (get total-produced producer-data) energy-amount)
    }))
    
    ;; Add listing to producer's list
    (add-listing-to-producer caller listing-id)
    
    ;; Increment listing ID
    (var-set next-listing-id (+ listing-id u1))
    
    (ok listing-id)
  )
)

;; Update energy price
(define-public (update-energy-price (new-price uint))
  (let
    (
      (caller tx-sender)
      (producer-data (unwrap! (map-get? producers caller) err-not-registered))
    )
    ;; Validation
    (asserts! (get is-active producer-data) err-not-registered)
    (asserts! (>= new-price min-price-per-kwh) err-invalid-price)
    
    ;; Update price
    (map-set producers caller (merge producer-data {
      price-per-kwh: new-price
    }))
    
    (ok true)
  )
)

;; Deactivate a listing
(define-public (deactivate-listing (listing-id uint))
  (let
    (
      (caller tx-sender)
      (listing-data (unwrap! (map-get? energy-listings listing-id) err-listing-not-found))
      (producer-data (unwrap! (map-get? producers caller) err-not-registered))
    )
    ;; Validation
    (asserts! (is-eq caller (get producer listing-data)) err-not-producer)
    (asserts! (get is-active listing-data) err-listing-inactive)
    
    ;; Deactivate listing
    (map-set energy-listings listing-id (merge listing-data {
      is-active: false
    }))
    
    ;; Update producer available energy
    (map-set producers caller (merge producer-data {
      available-energy: (- (get available-energy producer-data) (get energy-amount listing-data))
    }))
    
    (ok true)
  )
)

;; Purchase energy from a listing
(define-public (purchase-energy (listing-id uint) (energy-amount uint))
  (let
    (
      (buyer tx-sender)
      (listing-data (unwrap! (map-get? energy-listings listing-id) err-listing-not-found))
      (seller (get producer listing-data))
      (producer-data (unwrap! (map-get? producers seller) err-not-registered))
      (price-per-kwh (get price-per-kwh listing-data))
      (total-cost (unwrap! (calculate-energy-cost energy-amount price-per-kwh) err-invalid-amount))
      (transaction-id (var-get next-transaction-id))
    )
    ;; Validation
    (asserts! (get is-active listing-data) err-listing-inactive)
    (asserts! (>= (get energy-amount listing-data) energy-amount) err-insufficient-energy)
    (asserts! (>= energy-amount min-energy-amount) err-invalid-amount)
    (asserts! (not (is-eq buyer seller)) err-self-purchase)
    
    ;; Transfer STX from buyer to seller
    (unwrap! (stx-transfer? total-cost buyer seller) err-transfer-failed)
    
    ;; Update listing
    (if (is-eq (get energy-amount listing-data) energy-amount)
      ;; If all energy purchased, deactivate listing
      (map-set energy-listings listing-id (merge listing-data {
        energy-amount: u0,
        is-active: false
      }))
      ;; Otherwise, reduce available amount
      (map-set energy-listings listing-id (merge listing-data {
        energy-amount: (- (get energy-amount listing-data) energy-amount)
      }))
    )
    
    ;; Update producer data
    (map-set producers seller (merge producer-data {
      available-energy: (- (get available-energy producer-data) energy-amount),
      total-sold: (+ (get total-sold producer-data) energy-amount)
    }))
    
    ;; Register consumer if not already registered
    (if (is-none (map-get? consumers buyer))
      (begin
        (map-set consumers buyer {
          total-purchased: energy-amount,
          total-spent: total-cost,
          purchase-count: u1,
          registration-block: stacks-block-height
        })
        (var-set total-consumers (+ (var-get total-consumers) u1))
      )
      ;; Update existing consumer
      (let
        (
          (consumer-data (unwrap-panic (map-get? consumers buyer)))
        )
        (map-set consumers buyer (merge consumer-data {
          total-purchased: (+ (get total-purchased consumer-data) energy-amount),
          total-spent: (+ (get total-spent consumer-data) total-cost),
          purchase-count: (+ (get purchase-count consumer-data) u1)
        }))
      )
    )
    
    ;; Record transaction
    (map-set transactions transaction-id {
      buyer: buyer,
      seller: seller,
      energy-amount: energy-amount,
      total-price: total-cost,
      transaction-block: stacks-block-height
    })
    
    ;; Add to consumer's purchase history
    (add-purchase-to-consumer buyer transaction-id)
    
    ;; Update global statistics
    (var-set total-energy-traded (+ (var-get total-energy-traded) energy-amount))
    (var-set total-transactions (+ (var-get total-transactions) u1))
    (var-set next-transaction-id (+ transaction-id u1))
    
    (ok transaction-id)
  )
)

;; Deactivate producer account
(define-public (deactivate-producer)
  (let
    (
      (caller tx-sender)
      (producer-data (unwrap! (map-get? producers caller) err-not-registered))
    )
    ;; Validation
    (asserts! (get is-active producer-data) err-not-registered)
    
    ;; Deactivate
    (map-set producers caller (merge producer-data {
      is-active: false
    }))
    
    (ok true)
  )
)

;; Reactivate producer account
(define-public (reactivate-producer)
  (let
    (
      (caller tx-sender)
      (producer-data (unwrap! (map-get? producers caller) err-not-registered))
    )
    ;; Validation
    (asserts! (not (get is-active producer-data)) err-already-registered)
    
    ;; Reactivate
    (map-set producers caller (merge producer-data {
      is-active: true
    }))
    
    (ok true)
  )
)

