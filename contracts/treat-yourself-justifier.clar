;; treat-yourself-justifier
;; Reroutes savings into morale 'investments' with charts

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-amount (err u203))
(define-constant err-insufficient-budget (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-invalid-period (err u206))
(define-constant err-budget-expired (err u207))

;; Data Variables
(define-data-var next-budget-id uint u1)
(define-data-var next-expense-id uint u1)
(define-data-var total-budgets uint u0)
(define-data-var total-expenses uint u0)

;; Data Maps
(define-map treat-budgets
  { budget-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    total-amount: uint,
    spent-amount: uint,
    period-days: uint,
    start-block: uint,
    end-block: uint,
    is-active: bool,
    category: (string-ascii 30),
    justification-threshold: uint
  }
)

(define-map user-budget-ids
  { owner: principal, index: uint }
  { budget-id: uint }
)

(define-map user-budget-count
  { owner: principal }
  { count: uint }
)

(define-map treat-expenses
  { expense-id: uint }
  {
    budget-id: uint,
    owner: principal,
    description: (string-ascii 100),
    amount: uint,
    justification: (string-ascii 200),
    timestamp-block: uint,
    category: (string-ascii 30),
    morale-rating: uint
  }
)

(define-map budget-expense-ids
  { budget-id: uint, index: uint }
  { expense-id: uint }
)

(define-map budget-expense-count
  { budget-id: uint }
  { count: uint }
)

(define-map expense-tags
  { expense-id: uint, tag-index: uint }
  { tag: (string-ascii 20) }
)

(define-map morale-scores
  { owner: principal, period: uint }
  {
    total-invested: uint,
    average-morale: uint,
    expense-count: uint
  }
)

;; Private Functions
(define-private (increment-budget-count (owner principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? user-budget-count { owner: owner }))))
    )
    (map-set user-budget-count
      { owner: owner }
      { count: (+ current-count u1) }
    )
    (ok current-count)
  )
)

(define-private (increment-expense-count (budget-id uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? budget-expense-count { budget-id: budget-id }))))
    )
    (map-set budget-expense-count
      { budget-id: budget-id }
      { count: (+ current-count u1) }
    )
    (ok current-count)
  )
)

(define-private (calculate-end-block (start-block uint) (period-days uint))
  (+ start-block (* period-days u144))
)

(define-private (is-budget-expired (budget-id uint))
  (let
    (
      (current-block stacks-block-height)
    )
    (match (map-get? treat-budgets { budget-id: budget-id })
      budget (> current-block (get end-block budget))
      true
    )
  )
)

;; Public Functions
(define-public (create-budget
    (name (string-ascii 50))
    (total-amount uint)
    (period-days uint)
    (category (string-ascii 30))
    (justification-threshold uint)
  )
  (let
    (
      (budget-id (var-get next-budget-id))
      (user-index (unwrap! (increment-budget-count tx-sender) err-not-found))
      (end-block (calculate-end-block stacks-block-height period-days))
    )
    (asserts! (> total-amount u0) err-invalid-amount)
    (asserts! (> period-days u0) err-invalid-period)
    
    (map-set treat-budgets
      { budget-id: budget-id }
      {
        owner: tx-sender,
        name: name,
        total-amount: total-amount,
        spent-amount: u0,
        period-days: period-days,
        start-block: stacks-block-height,
        end-block: end-block,
        is-active: true,
        category: category,
        justification-threshold: justification-threshold
      }
    )
    
    (map-set user-budget-ids
      { owner: tx-sender, index: user-index }
      { budget-id: budget-id }
    )
    
    (var-set next-budget-id (+ budget-id u1))
    (var-set total-budgets (+ (var-get total-budgets) u1))
    
    (ok budget-id)
  )
)

(define-public (add-expense
    (budget-id uint)
    (description (string-ascii 100))
    (amount uint)
    (justification (string-ascii 200))
    (category (string-ascii 30))
    (morale-rating uint)
  )
  (let
    (
      (budget (unwrap! (map-get? treat-budgets { budget-id: budget-id }) err-not-found))
      (expense-id (var-get next-expense-id))
      (expense-index (unwrap! (increment-expense-count budget-id) err-not-found))
      (new-spent (+ (get spent-amount budget) amount))
    )
    (asserts! (is-eq tx-sender (get owner budget)) err-unauthorized)
    (asserts! (get is-active budget) err-not-found)
    (asserts! (<= stacks-block-height (get end-block budget)) err-budget-expired)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= new-spent (get total-amount budget)) err-insufficient-budget)
    (asserts! (<= morale-rating u10) err-invalid-amount)
    
    (map-set treat-expenses
      { expense-id: expense-id }
      {
        budget-id: budget-id,
        owner: tx-sender,
        description: description,
        amount: amount,
        justification: justification,
        timestamp-block: stacks-block-height,
        category: category,
        morale-rating: morale-rating
      }
    )
    
    (map-set budget-expense-ids
      { budget-id: budget-id, index: expense-index }
      { expense-id: expense-id }
    )
    
    (map-set treat-budgets
      { budget-id: budget-id }
      (merge budget { spent-amount: new-spent })
    )
    
    (var-set next-expense-id (+ expense-id u1))
    (var-set total-expenses (+ (var-get total-expenses) u1))
    
    (ok expense-id)
  )
)

(define-public (update-budget-amount (budget-id uint) (new-amount uint))
  (let
    (
      (budget (unwrap! (map-get? treat-budgets { budget-id: budget-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner budget)) err-unauthorized)
    (asserts! (> new-amount u0) err-invalid-amount)
    (asserts! (>= new-amount (get spent-amount budget)) err-insufficient-budget)
    
    (map-set treat-budgets
      { budget-id: budget-id }
      (merge budget { total-amount: new-amount })
    )
    
    (ok true)
  )
)

(define-public (close-budget (budget-id uint))
  (let
    (
      (budget (unwrap! (map-get? treat-budgets { budget-id: budget-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner budget)) err-unauthorized)
    
    (map-set treat-budgets
      { budget-id: budget-id }
      (merge budget { is-active: false })
    )
    
    (ok true)
  )
)

(define-public (reopen-budget (budget-id uint) (new-period-days uint))
  (let
    (
      (budget (unwrap! (map-get? treat-budgets { budget-id: budget-id }) err-not-found))
      (new-end-block (calculate-end-block stacks-block-height new-period-days))
    )
    (asserts! (is-eq tx-sender (get owner budget)) err-unauthorized)
    (asserts! (> new-period-days u0) err-invalid-period)
    
    (map-set treat-budgets
      { budget-id: budget-id }
      (merge budget {
        is-active: true,
        start-block: stacks-block-height,
        end-block: new-end-block,
        period-days: new-period-days,
        spent-amount: u0
      })
    )
    
    (ok true)
  )
)

(define-public (update-morale-score (owner principal) (period uint))
  (let
    (
      (budget-count (default-to u0 (get count (map-get? user-budget-count { owner: owner }))))
      (morale-data (calculate-morale-metrics owner budget-count))
    )
    (map-set morale-scores
      { owner: owner, period: period }
      morale-data
    )
    (ok morale-data)
  )
)

;; Read-only Functions
(define-read-only (get-budget (budget-id uint))
  (ok (map-get? treat-budgets { budget-id: budget-id }))
)

(define-read-only (get-expense (expense-id uint))
  (ok (map-get? treat-expenses { expense-id: expense-id }))
)

(define-read-only (get-remaining-budget (budget-id uint))
  (match (map-get? treat-budgets { budget-id: budget-id })
    budget (ok (- (get total-amount budget) (get spent-amount budget)))
    err-not-found
  )
)

(define-read-only (get-user-budget-count (owner principal))
  (ok (default-to u0 (get count (map-get? user-budget-count { owner: owner }))))
)

(define-read-only (get-user-budget-id (owner principal) (index uint))
  (ok (map-get? user-budget-ids { owner: owner, index: index }))
)

(define-read-only (get-budget-expense-count (budget-id uint))
  (ok (default-to u0 (get count (map-get? budget-expense-count { budget-id: budget-id }))))
)

(define-read-only (get-budget-expense-id (budget-id uint) (index uint))
  (ok (map-get? budget-expense-ids { budget-id: budget-id, index: index }))
)

(define-read-only (get-total-budgets)
  (ok (var-get total-budgets))
)

(define-read-only (get-total-expenses)
  (ok (var-get total-expenses))
)

(define-read-only (calculate-budget-utilization (budget-id uint))
  (match (map-get? treat-budgets { budget-id: budget-id })
    budget 
      (if (> (get total-amount budget) u0)
        (ok (/ (* (get spent-amount budget) u100) (get total-amount budget)))
        (ok u0)
      )
    err-not-found
  )
)

(define-read-only (get-morale-score (owner principal) (period uint))
  (ok (map-get? morale-scores { owner: owner, period: period }))
)

(define-private (calculate-morale-metrics (owner principal) (budget-count uint))
  (let
    (
      (result (fold calculate-morale-iter 
        (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9) 
        { owner: owner, total-invested: u0, total-morale: u0, expense-count: u0, max-index: budget-count }
      ))
    )
    { 
      total-invested: (get total-invested result), 
      average-morale: (if (> (get expense-count result) u0) (/ (get total-morale result) (get expense-count result)) u0), 
      expense-count: (get expense-count result) 
    }
  )
)

(define-private (calculate-morale-iter (index uint) (state { owner: principal, total-invested: uint, total-morale: uint, expense-count: uint, max-index: uint }))
  (if (< index (get max-index state))
    (match (map-get? user-budget-ids { owner: (get owner state), index: index })
      budget-id-data
        (match (map-get? treat-budgets { budget-id: (get budget-id budget-id-data) })
          budget
            (merge state {
              total-invested: (+ (get total-invested state) (get spent-amount budget)),
              expense-count: (+ (get expense-count state) (default-to u0 (get count (map-get? budget-expense-count { budget-id: (get budget-id budget-id-data) }))))
            })
          state
        )
      state
    )
    state
  )
)

(define-read-only (get-active-budgets (owner principal))
  (let
    (
      (count (default-to u0 (get count (map-get? user-budget-count { owner: owner }))))
    )
    (ok (fold get-active-budgets-iter (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9) { owner: owner, active-count: u0, max-index: count }))
  )
)

(define-private (get-active-budgets-iter (index uint) (state { owner: principal, active-count: uint, max-index: uint }))
  (if (< index (get max-index state))
    (match (map-get? user-budget-ids { owner: (get owner state), index: index })
      budget-id-data
        (match (map-get? treat-budgets { budget-id: (get budget-id budget-id-data) })
          budget
            (if (get is-active budget)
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


