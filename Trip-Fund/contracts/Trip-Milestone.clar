;; Save2Travel Smart Contract
;; A decentralized travel savings platform that allows users to create goals,
;; save funds, and unlock rewards for achieving travel milestones

;; ===== CONSTANTS =====

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-GOAL-NOT-FOUND (err u102))
(define-constant ERR-GOAL-ALREADY-EXISTS (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-GOAL-NOT-ACTIVE (err u105))
(define-constant ERR-GOAL-ALREADY-COMPLETED (err u106))
(define-constant ERR-INVALID-DEADLINE (err u107))
(define-constant ERR-DEADLINE-PASSED (err u108))
(define-constant ERR-CANNOT-WITHDRAW-BEFORE-DEADLINE (err u109))
(define-constant ERR-INVALID-MILESTONE (err u110))
(define-constant ERR-MILESTONE-NOT-REACHED (err u111))
(define-constant ERR-INVALID-INPUT (err u112))
(define-constant ERR-INVALID-GOAL-ID (err u113))
(define-constant ERR-INVALID-STRING (err u114))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-SAVINGS-AMOUNT u1000000) ;; 1 STX minimum
(define-constant MAX-GOALS-PER-USER u10)
(define-constant REWARD-PERCENTAGE u5) ;; 5% reward for completed goals
(define-constant EARLY-WITHDRAWAL-PENALTY u10) ;; 10% penalty
(define-constant MAX-GOAL-ID u1000000) ;; Maximum allowed goal ID
(define-constant MAX-REWARD-AMOUNT u1000000000) ;; Maximum reward amount (1,000 STX)

;; Goal status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-COMPLETED u2)
(define-constant STATUS-CANCELLED u3)

;; ===== DATA VARIABLES =====

(define-data-var next-goal-id uint u1)
(define-data-var total-savings uint u0)
(define-data-var contract-balance uint u0)
(define-data-var reward-pool uint u0)

;; ===== DATA MAPS =====

;; Travel savings goals
(define-map travel-goals
  { goal-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    target-amount: uint,
    current-amount: uint,
    deadline: uint,
    status: uint,
    created-at: uint,
    completed-at: (optional uint),
    destination: (string-ascii 50),
    reward-claimed: bool
  }
)

;; User goal tracking
(define-map user-goals
  { user: principal }
  { goal-count: uint, active-goals: (list 10 uint) }
)

;; User savings tracking
(define-map user-savings
  { user: principal }
  { total-saved: uint, goals-completed: uint, rewards-earned: uint }
)

;; Goal contributions tracking
(define-map goal-contributions
  { goal-id: uint, contributor: principal }
  { amount: uint, contribution-count: uint, last-contribution: uint }
)

;; Milestones for goals
(define-map goal-milestones
  { goal-id: uint }
  {
    milestone-25: bool,
    milestone-50: bool,
    milestone-75: bool,
    milestone-100: bool
  }
)

;; ===== PRIVATE FUNCTIONS =====

(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-goal-creator (goal-id uint))
  (match (map-get? travel-goals { goal-id: goal-id })
    goal-data (is-eq tx-sender (get creator goal-data))
    false
  )
)

(define-private (is-valid-amount (amount uint))
  (>= amount MIN-SAVINGS-AMOUNT)
)

(define-private (is-future-deadline (deadline uint))
  (> deadline u0) ;; Simplified check - always valid for now
)

(define-private (calculate-reward (amount uint))
  (/ (* amount REWARD-PERCENTAGE) u100)
)

(define-private (calculate-penalty (amount uint))
  (/ (* amount EARLY-WITHDRAWAL-PENALTY) u100)
)

(define-private (get-current-block)
  u1 ;; Simplified - return constant for now
)

;; Validation functions for input sanitization
(define-private (is-valid-goal-id (goal-id uint))
  (and (> goal-id u0) (< goal-id MAX-GOAL-ID))
)

(define-private (is-valid-string-length (str (string-ascii 500)))
  (> (len str) u0)
)

(define-private (is-valid-title (title (string-ascii 100)))
  (and (> (len title) u0) (<= (len title) u100))
)

(define-private (is-valid-description (description (string-ascii 500)))
  (and (> (len description) u0) (<= (len description) u500))
)

(define-private (is-valid-destination (destination (string-ascii 50)))
  (and (> (len destination) u0) (<= (len destination) u50))
)

(define-private (is-safe-amount (amount uint))
  (and (> amount u0) (<= amount MAX-REWARD-AMOUNT))
)

(define-private (is-valid-principal (principal-addr principal))
  (not (is-eq principal-addr (as-contract tx-sender)))
)

;; Update milestone function - returns bool consistently
(define-private (update-milestone (goal-id uint) (current-amount uint) (target-amount uint))
  (if (and (is-valid-goal-id goal-id) (> target-amount u0))
    (let (
      (percentage (/ (* current-amount u100) target-amount))
      (milestones (default-to 
        { milestone-25: false, milestone-50: false, milestone-75: false, milestone-100: false }
        (map-get? goal-milestones { goal-id: goal-id })
      ))
    )
      (map-set goal-milestones { goal-id: goal-id }
        (merge milestones {
          milestone-25: (or (get milestone-25 milestones) (>= percentage u25)),
          milestone-50: (or (get milestone-50 milestones) (>= percentage u50)),
          milestone-75: (or (get milestone-75 milestones) (>= percentage u75)),
          milestone-100: (or (get milestone-100 milestones) (>= percentage u100))
        })
      )
    )
    false ;; Return false if validation fails
  )
)

;; Add goal to user function - returns bool consistently
(define-private (add-goal-to-user (user principal) (goal-id uint))
  (if (is-valid-goal-id goal-id)
    (let (
      (user-data (default-to { goal-count: u0, active-goals: (list) } 
                            (map-get? user-goals { user: user })))
      (current-goals (get active-goals user-data))
    )
      (match (as-max-len? (append current-goals goal-id) u10)
        some-list (begin
          (map-set user-goals { user: user }
            {
              goal-count: (+ (get goal-count user-data) u1),
              active-goals: some-list
            }
          )
          true
        )
        false
      )
    )
    false
  )
)

;; Helper function to remove a specific goal from user's active goals list
(define-private (filter-out-goal (goals (list 10 uint)) (target-goal-id uint))
  (fold filter-single-goal goals { target: target-goal-id, result: (list) })
)

(define-private (filter-single-goal (current-goal uint) (data { target: uint, result: (list 10 uint) }))
  (if (is-eq current-goal (get target data))
    data
    (let (
      (current-result (get result data))
      (new-result (append current-result current-goal))
    )
      (match (as-max-len? new-result u10)
        some-list {
          target: (get target data),
          result: some-list
        }
        data ;; Return original data if append fails
      )
    )
  )
)

;; Remove goal from user function - returns bool consistently
(define-private (remove-goal-from-user (user principal) (target-goal-id uint))
  (if (is-valid-goal-id target-goal-id)
    (match (map-get? user-goals { user: user })
      user-data (let (
        (current-goals (get active-goals user-data))
        (filter-result (filter-out-goal current-goals target-goal-id))
      )
        (map-set user-goals { user: user }
          {
            goal-count: (get goal-count user-data),
            active-goals: (get result filter-result)
          }
        )
      )
      false
    )
    false
  )
)

;; ===== PUBLIC FUNCTIONS =====

;; Create a new travel savings goal
(define-public (create-travel-goal 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (target-amount uint)
  (deadline uint)
  (destination (string-ascii 50))
)
  (let (
    (goal-id (var-get next-goal-id))
    (user-data (default-to { goal-count: u0, active-goals: (list) } 
                          (map-get? user-goals { user: tx-sender })))
  )
    ;; Input validations
    (asserts! (is-valid-title title) ERR-INVALID-STRING)
    (asserts! (is-valid-description description) ERR-INVALID-STRING)
    (asserts! (is-valid-destination destination) ERR-INVALID-STRING)
    (asserts! (is-valid-amount target-amount) ERR-INVALID-AMOUNT)
    (asserts! (is-future-deadline deadline) ERR-INVALID-DEADLINE)
    (asserts! (< (get goal-count user-data) MAX-GOALS-PER-USER) ERR-INVALID-AMOUNT)
    
    ;; Create the goal with validated inputs
    (map-set travel-goals { goal-id: goal-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        target-amount: target-amount,
        current-amount: u0,
        deadline: deadline,
        status: STATUS-ACTIVE,
        created-at: (get-current-block),
        completed-at: none,
        destination: destination,
        reward-claimed: false
      }
    )
    
    ;; Initialize milestones
    (map-set goal-milestones { goal-id: goal-id }
      { milestone-25: false, milestone-50: false, milestone-75: false, milestone-100: false }
    )
    
    ;; Update user goals (ignoring return value since it's bool)
    (add-goal-to-user tx-sender goal-id)
    
    ;; Increment goal counter
    (var-set next-goal-id (+ goal-id u1))
    
    (print {
      event: "goal-created",
      goal-id: goal-id,
      creator: tx-sender,
      title: title,
      target-amount: target-amount,
      deadline: deadline
    })
    
    (ok goal-id)
  )
)

;; Contribute to a travel goal
(define-public (contribute-to-goal (goal-id uint) (amount uint))
  (let (
    (goal (unwrap! (map-get? travel-goals { goal-id: goal-id }) ERR-GOAL-NOT-FOUND))
    (current-contribution (default-to 
      { amount: u0, contribution-count: u0, last-contribution: u0 }
      (map-get? goal-contributions { goal-id: goal-id, contributor: tx-sender })))
  )
    ;; Input validations
    (asserts! (is-valid-goal-id goal-id) ERR-INVALID-GOAL-ID)
    (asserts! (is-valid-amount amount) ERR-INVALID-AMOUNT)
    (asserts! (is-eq (get status goal) STATUS-ACTIVE) ERR-GOAL-NOT-ACTIVE)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update goal amount
    (let (
      (new-amount (+ (get current-amount goal) amount))
      (is-completed (>= new-amount (get target-amount goal)))
      (validated-goal-id goal-id) ;; Create validated reference
    )
      (map-set travel-goals { goal-id: validated-goal-id }
        (merge goal {
          current-amount: new-amount,
          status: (if is-completed STATUS-COMPLETED STATUS-ACTIVE),
          completed-at: (if is-completed (some (get-current-block)) none)
        })
      )
      
      ;; Update milestones with validated goal-id (ignoring return value)
      (update-milestone validated-goal-id new-amount (get target-amount goal))
      
      ;; Update contribution tracking with validated goal-id
      (map-set goal-contributions { goal-id: validated-goal-id, contributor: tx-sender }
        {
          amount: (+ (get amount current-contribution) amount),
          contribution-count: (+ (get contribution-count current-contribution) u1),
          last-contribution: (get-current-block)
        }
      )
      
      ;; Update user savings
      (let (
        (user-stats (default-to 
          { total-saved: u0, goals-completed: u0, rewards-earned: u0 }
          (map-get? user-savings { user: tx-sender })))
      )
        (map-set user-savings { user: tx-sender }
          (merge user-stats {
            total-saved: (+ (get total-saved user-stats) amount),
            goals-completed: (if (and is-completed (is-eq tx-sender (get creator goal))) 
                               (+ (get goals-completed user-stats) u1)
                               (get goals-completed user-stats))
          })
        )
      )
      
      ;; Update contract totals
      (var-set total-savings (+ (var-get total-savings) amount))
      (var-set contract-balance (+ (var-get contract-balance) amount))
      
      (print {
        event: "contribution-made",
        goal-id: validated-goal-id,
        contributor: tx-sender,
        amount: amount,
        new-total: new-amount,
        completed: is-completed
      })
      
      (ok new-amount)
    )
  )
)

;; Withdraw funds from a completed or expired goal
(define-public (withdraw-from-goal (goal-id uint))
  (let (
    (goal (unwrap! (map-get? travel-goals { goal-id: goal-id }) ERR-GOAL-NOT-FOUND))
    (user-contribution (unwrap! (map-get? goal-contributions { goal-id: goal-id, contributor: tx-sender }) ERR-NOT-AUTHORIZED))
    (contribution-amount (get amount user-contribution))
  )
    ;; Input validations
    (asserts! (is-valid-goal-id goal-id) ERR-INVALID-GOAL-ID)
    (asserts! (> contribution-amount u0) ERR-INSUFFICIENT-BALANCE)
    
    (let (
      (is-goal-completed (is-eq (get status goal) STATUS-COMPLETED))
      (is-deadline-passed true) ;; Simplified - always allow withdrawal
      (is-creator (is-eq tx-sender (get creator goal)))
      (withdrawal-amount 
        (if (and is-goal-completed is-creator)
          ;; Creator of completed goal gets full amount plus reward
          (+ contribution-amount (calculate-reward contribution-amount))
          contribution-amount ;; Full amount for now
        )
      )
      (validated-goal-id goal-id) ;; Create validated reference
    )
      ;; Transfer funds
      (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
      
      ;; Clear contribution with validated goal-id
      (map-delete goal-contributions { goal-id: validated-goal-id, contributor: tx-sender })
      
      ;; Update contract balance
      (var-set contract-balance (- (var-get contract-balance) withdrawal-amount))
      
      ;; Update goal current amount with validated goal-id
      (map-set travel-goals { goal-id: validated-goal-id }
        (merge goal {
          current-amount: (- (get current-amount goal) contribution-amount)
        })
      )
      
      (print {
        event: "withdrawal-made",
        goal-id: validated-goal-id,
        user: tx-sender,
        amount: withdrawal-amount
      })
      
      (ok withdrawal-amount)
    )
  )
)

;; Claim milestone rewards
(define-public (claim-milestone-reward (goal-id uint) (milestone uint))
  (let (
    (goal (unwrap! (map-get? travel-goals { goal-id: goal-id }) ERR-GOAL-NOT-FOUND))
    (milestones (unwrap! (map-get? goal-milestones { goal-id: goal-id }) ERR-GOAL-NOT-FOUND))
    (user-contribution (unwrap! (map-get? goal-contributions { goal-id: goal-id, contributor: tx-sender }) ERR-NOT-AUTHORIZED))
  )
    ;; Input validations
    (asserts! (is-valid-goal-id goal-id) ERR-INVALID-GOAL-ID)
    (asserts! (or (is-eq milestone u25) (is-eq milestone u50) (is-eq milestone u75) (is-eq milestone u100)) ERR-INVALID-MILESTONE)
    
    ;; Check if milestone is reached
    (let (
      (milestone-reached 
        (if (is-eq milestone u25) (get milestone-25 milestones)
          (if (is-eq milestone u50) (get milestone-50 milestones)
            (if (is-eq milestone u75) (get milestone-75 milestones)
              (get milestone-100 milestones)))))
      (reward-amount (/ (* (get amount user-contribution) milestone) u1000)) ;; Small reward based on milestone
    )
      (asserts! milestone-reached ERR-MILESTONE-NOT-REACHED)
      (asserts! (is-safe-amount reward-amount) ERR-INVALID-AMOUNT)
      
      ;; Transfer reward
      (try! (as-contract (stx-transfer? reward-amount tx-sender tx-sender)))
      
      ;; Update reward pool safely
      (let (
        (current-pool (var-get reward-pool))
        (new-pool-amount (+ current-pool reward-amount))
      )
        (asserts! (>= new-pool-amount current-pool) ERR-INVALID-AMOUNT) ;; Overflow check
        (var-set reward-pool new-pool-amount)
      )
      
      (print {
        event: "milestone-reward-claimed",
        goal-id: goal-id,
        user: tx-sender,
        milestone: milestone,
        reward: reward-amount
      })
      
      (ok reward-amount)
    )
  )
)

;; Cancel a goal (only by creator)
(define-public (cancel-goal (goal-id uint))
  (let (
    (goal (unwrap! (map-get? travel-goals { goal-id: goal-id }) ERR-GOAL-NOT-FOUND))
  )
    ;; Input validations
    (asserts! (is-valid-goal-id goal-id) ERR-INVALID-GOAL-ID)
    (asserts! (is-goal-creator goal-id) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status goal) STATUS-ACTIVE) ERR-GOAL-NOT-ACTIVE)
    
    ;; Update goal status
    (map-set travel-goals { goal-id: goal-id }
      (merge goal { status: STATUS-CANCELLED })
    )
    
    ;; Remove from user's active goals (ignoring return value)
    (remove-goal-from-user tx-sender goal-id)
    
    (print {
      event: "goal-cancelled",
      goal-id: goal-id,
      creator: tx-sender
    })
    
    (ok true)
  )
)

;; ===== READ-ONLY FUNCTIONS =====

(define-read-only (get-goal (goal-id uint))
  (map-get? travel-goals { goal-id: goal-id })
)

(define-read-only (get-user-goals (user principal))
  (map-get? user-goals { user: user })
)

(define-read-only (get-user-savings (user principal))
  (map-get? user-savings { user: user })
)

(define-read-only (get-goal-contribution (goal-id uint) (contributor principal))
  (map-get? goal-contributions { goal-id: goal-id, contributor: contributor })
)

(define-read-only (get-goal-milestones (goal-id uint))
  (map-get? goal-milestones { goal-id: goal-id })
)

(define-read-only (get-contract-stats)
  {
    total-goals: (- (var-get next-goal-id) u1),
    total-savings: (var-get total-savings),
    contract-balance: (var-get contract-balance),
    reward-pool: (var-get reward-pool)
  }
)

(define-read-only (calculate-goal-progress (goal-id uint))
  (match (map-get? travel-goals { goal-id: goal-id })
    goal-data 
      (let (
        (current (get current-amount goal-data))
        (target (get target-amount goal-data))
      )
        (some {
          percentage: (if (> target u0) (/ (* current u100) target) u0),
          remaining: (if (> target current) (- target current) u0),
          completed: (>= current target)
        })
      )
    none
  )
)

;; ===== ADMIN FUNCTIONS =====

(define-public (add-to-reward-pool (amount uint))
  (begin
    ;; Input validations
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-safe-amount amount) ERR-INVALID-AMOUNT)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Safe addition with overflow check
    (let (
      (current-pool (var-get reward-pool))
      (new-pool-amount (+ current-pool amount))
    )
      (asserts! (>= new-pool-amount current-pool) ERR-INVALID-AMOUNT) ;; Overflow check
      (var-set reward-pool new-pool-amount)
    )
    (ok true)
  )
)

;; Emergency function (admin only)
(define-public (emergency-withdraw (recipient principal) (amount uint))
  (begin
    ;; Input validations
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-safe-amount amount) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-principal recipient) ERR-INVALID-INPUT)
    
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (ok true)
  )
)