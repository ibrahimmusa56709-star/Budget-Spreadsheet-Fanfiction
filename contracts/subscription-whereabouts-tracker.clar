;; subscription-whereabouts-tracker
;; Maps recurring charges to memories of free trials long past

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-invalid-frequency (err u104))
(define-constant err-unauthorized (err u105))

;; Data Variables
(define-data-var next-subscription-id uint u1)
(define-data-var total-subscriptions uint u0)

;; Data Maps
(define-map subscriptions
  { subscription-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    amount: uint,
    frequency-days: uint,
    start-block: uint,
    is-active: bool,
    was-free-trial: bool,
    trial-end-block: (optional uint),
    last-payment-block: uint,
    total-paid: uint,
    category: (string-ascii 30)
  }
)

(define-map user-subscription-ids
  { owner: principal, index: uint }
  { subscription-id: uint }
)

(define-map user-subscription-count
  { owner: principal }
  { count: uint }
)

(define-map subscription-history
  { subscription-id: uint, event-index: uint }
  {
    event-type: (string-ascii 20),
    block-height: uint,
    amount: uint,
    notes: (string-ascii 100)
  }
)

(define-map subscription-event-count
  { subscription-id: uint }
  { count: uint }
)

;; Private Functions
(define-private (increment-subscription-count (owner principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? user-subscription-count { owner: owner }))))
    )
    (map-set user-subscription-count
      { owner: owner }
      { count: (+ current-count u1) }
    )
    (ok current-count)
  )
)

(define-private (add-subscription-history (sub-id uint) (event-type (string-ascii 20)) (amount uint) (notes (string-ascii 100)))
  (let
    (
      (current-count (default-to u0 (get count (map-get? subscription-event-count { subscription-id: sub-id }))))
      (current-block stacks-block-height)
    )
    (map-set subscription-history
      { subscription-id: sub-id, event-index: current-count }
      {
        event-type: event-type,
        block-height: current-block,
        amount: amount,
        notes: notes
      }
    )
    (map-set subscription-event-count
      { subscription-id: sub-id }
      { count: (+ current-count u1) }
    )
    (ok true)
  )
)

;; Public Functions
(define-public (add-subscription
    (name (string-ascii 50))
    (amount uint)
    (frequency-days uint)
    (was-free-trial bool)
    (trial-end-block (optional uint))
    (category (string-ascii 30))
  )
  (let
    (
      (subscription-id (var-get next-subscription-id))
      (user-index (unwrap! (increment-subscription-count tx-sender) err-not-found))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> frequency-days u0) err-invalid-frequency)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      {
        owner: tx-sender,
        name: name,
        amount: amount,
        frequency-days: frequency-days,
        start-block: stacks-block-height,
        is-active: true,
        was-free-trial: was-free-trial,
        trial-end-block: trial-end-block,
        last-payment-block: stacks-block-height,
        total-paid: u0,
        category: category
      }
    )
    
    (map-set user-subscription-ids
      { owner: tx-sender, index: user-index }
      { subscription-id: subscription-id }
    )
    
    (unwrap! (add-subscription-history subscription-id "created" amount "Subscription added") err-not-found)
    
    (var-set next-subscription-id (+ subscription-id u1))
    (var-set total-subscriptions (+ (var-get total-subscriptions) u1))
    
    (ok subscription-id)
  )
)

(define-public (update-subscription
    (subscription-id uint)
    (new-amount uint)
    (new-frequency uint)
  )
  (let
    (
      (subscription (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner subscription)) err-unauthorized)
    (asserts! (> new-amount u0) err-invalid-amount)
    (asserts! (> new-frequency u0) err-invalid-frequency)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription {
        amount: new-amount,
        frequency-days: new-frequency
      })
    )
    
    (unwrap! (add-subscription-history subscription-id "updated" new-amount "Subscription details updated") err-not-found)
    
    (ok true)
  )
)

(define-public (cancel-subscription (subscription-id uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner subscription)) err-unauthorized)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription { is-active: false })
    )
    
    (unwrap! (add-subscription-history subscription-id "cancelled" u0 "Subscription cancelled") err-not-found)
    
    (ok true)
  )
)

(define-public (reactivate-subscription (subscription-id uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner subscription)) err-unauthorized)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription {
        is-active: true,
        last-payment-block: stacks-block-height
      })
    )
    
    (unwrap! (add-subscription-history subscription-id "reactivated" (get amount subscription) "Subscription reactivated") err-not-found)
    
    (ok true)
  )
)

(define-public (record-payment (subscription-id uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
      (amount (get amount subscription))
      (new-total (+ (get total-paid subscription) amount))
    )
    (asserts! (is-eq tx-sender (get owner subscription)) err-unauthorized)
    (asserts! (get is-active subscription) err-not-found)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription {
        last-payment-block: stacks-block-height,
        total-paid: new-total
      })
    )
    
    (unwrap! (add-subscription-history subscription-id "payment" amount "Payment recorded") err-not-found)
    
    (ok new-total)
  )
)

;; Read-only Functions
(define-read-only (get-subscription (subscription-id uint))
  (ok (map-get? subscriptions { subscription-id: subscription-id }))
)

(define-read-only (get-user-subscription-count (owner principal))
  (ok (default-to u0 (get count (map-get? user-subscription-count { owner: owner }))))
)

(define-read-only (get-user-subscription-id (owner principal) (index uint))
  (ok (map-get? user-subscription-ids { owner: owner, index: index }))
)

(define-read-only (get-subscription-history (subscription-id uint) (event-index uint))
  (ok (map-get? subscription-history { subscription-id: subscription-id, event-index: event-index }))
)

(define-read-only (get-total-subscriptions)
  (ok (var-get total-subscriptions))
)

(define-read-only (calculate-monthly-cost (owner principal))
  (let
    (
      (count (default-to u0 (get count (map-get? user-subscription-count { owner: owner }))))
    )
    (ok (fold calculate-user-monthly-cost-iter (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9) { owner: owner, total: u0, max-index: count }))
  )
)

(define-private (calculate-user-monthly-cost-iter (index uint) (state { owner: principal, total: uint, max-index: uint }))
  (if (< index (get max-index state))
    (match (map-get? user-subscription-ids { owner: (get owner state), index: index })
      sub-id-data
        (match (map-get? subscriptions { subscription-id: (get subscription-id sub-id-data) })
          subscription
            (if (get is-active subscription)
              (merge state { total: (+ (get total state) (/ (* (get amount subscription) u30) (get frequency-days subscription))) })
              state
            )
          state
        )
      state
    )
    state
  )
)

(define-read-only (get-active-subscriptions (owner principal))
  (let
    (
      (count (default-to u0 (get count (map-get? user-subscription-count { owner: owner }))))
    )
    (ok (fold get-active-subscriptions-iter (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9) { owner: owner, active-count: u0, max-index: count }))
  )
)

(define-private (get-active-subscriptions-iter (index uint) (state { owner: principal, active-count: uint, max-index: uint }))
  (if (< index (get max-index state))
    (match (map-get? user-subscription-ids { owner: (get owner state), index: index })
      sub-id-data
        (match (map-get? subscriptions { subscription-id: (get subscription-id sub-id-data) })
          subscription
            (if (get is-active subscription)
              (merge state { active-count: (+ (get active-count state) u1) })
              state
            )
          state
        )
      state
    )
    state
  )
)

;; title: subscription-whereabouts-tracker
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

