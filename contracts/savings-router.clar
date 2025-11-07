;; Savings Router Contract
;; Smart contract for routing and orchestration of savings interactions
;; Focus on privacy, verifiability, and low-friction UX

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-account-not-found (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-transfer-failed (err u106))
(define-constant err-invalid-principal (err u107))
(define-constant err-contract-paused (err u108))
(define-constant err-minimum-deposit (err u109))
(define-constant err-withdrawal-limit (err u110))

;; Minimum deposit amount (0.1 STX)
(define-constant min-deposit-amount u100000)

;; Maximum withdrawal per transaction (1000 STX)
(define-constant max-withdrawal-amount u1000000000)

;; Interest rate basis points (e.g., 500 = 5%)
(define-constant interest-rate-bps u500)

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var total-deposits uint u0)
(define-data-var total-withdrawals uint u0)
(define-data-var account-counter uint u0)

;; Data Maps
(define-map accounts
  principal
  {
    balance: uint,
    total-deposited: uint,
    total-withdrawn: uint,
    account-created-at: uint,
    last-interaction: uint,
    interest-earned: uint,
    is-active: bool
  }
)

(define-map account-metadata
  principal
  {
    account-id: uint,
    privacy-enabled: bool,
    notification-enabled: bool
  }
)

(define-map deposit-history
  { account: principal, deposit-id: uint }
  {
    amount: uint,
    timestamp: uint,
    block-height: uint
  }
)

(define-map withdrawal-history
  { account: principal, withdrawal-id: uint }
  {
    amount: uint,
    timestamp: uint,
    block-height: uint
  }
)

(define-map deposit-counters principal uint)
(define-map withdrawal-counters principal uint)

;; Private Functions

(define-private (calculate-interest (balance uint) (blocks-passed uint))
  ;; Simple interest calculation based on blocks passed
  ;; Interest = (balance * rate * blocks) / (10000 * blocks-per-year)
  ;; Assuming ~52560 blocks per year (10 min block time)
  (/ (* (* balance interest-rate-bps) blocks-passed) u525600000)
)

(define-private (update-account-interest (account principal))
  (let
    (
      (account-data (unwrap! (map-get? accounts account) false))
      (current-block stacks-block-height)
      (last-interaction (get last-interaction account-data))
      (blocks-passed (- current-block last-interaction))
      (current-balance (get balance account-data))
      (interest (calculate-interest current-balance blocks-passed))
    )
    (map-set accounts
      account
      (merge account-data {
        balance: (+ current-balance interest),
        interest-earned: (+ (get interest-earned account-data) interest),
        last-interaction: current-block
      })
    )
    true
  )
)

;; Read-Only Functions

(define-read-only (get-balance (account principal))
  (ok (get balance (default-to 
    { balance: u0, total-deposited: u0, total-withdrawn: u0, 
      account-created-at: u0, last-interaction: u0, 
      interest-earned: u0, is-active: false }
    (map-get? accounts account))))
)

(define-read-only (get-account-info (account principal))
  (ok (map-get? accounts account))
)

(define-read-only (get-account-metadata (account principal))
  (ok (map-get? account-metadata account))
)

(define-read-only (get-total-deposited (account principal))
  (ok (get total-deposited (default-to 
    { balance: u0, total-deposited: u0, total-withdrawn: u0, 
      account-created-at: u0, last-interaction: u0, 
      interest-earned: u0, is-active: false }
    (map-get? accounts account))))
)

(define-read-only (get-total-withdrawn (account principal))
  (ok (get total-withdrawn (default-to 
    { balance: u0, total-deposited: u0, total-withdrawn: u0, 
      account-created-at: u0, last-interaction: u0, 
      interest-earned: u0, is-active: false }
    (map-get? accounts account))))
)

(define-read-only (get-interest-earned (account principal))
  (ok (get interest-earned (default-to 
    { balance: u0, total-deposited: u0, total-withdrawn: u0, 
      account-created-at: u0, last-interaction: u0, 
      interest-earned: u0, is-active: false }
    (map-get? accounts account))))
)

(define-read-only (get-contract-stats)
  (ok {
    total-deposits: (var-get total-deposits),
    total-withdrawals: (var-get total-withdrawals),
    account-counter: (var-get account-counter),
    is-paused: (var-get contract-paused)
  })
)

(define-read-only (get-deposit-history (account principal) (deposit-id uint))
  (ok (map-get? deposit-history { account: account, deposit-id: deposit-id }))
)

(define-read-only (get-withdrawal-history (account principal) (withdrawal-id uint))
  (ok (map-get? withdrawal-history { account: account, withdrawal-id: withdrawal-id }))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-minimum-deposit)
  (ok min-deposit-amount)
)

(define-read-only (get-maximum-withdrawal)
  (ok max-withdrawal-amount)
)

;; Public Functions

(define-public (create-account (privacy-enabled bool))
  (let
    (
      (account tx-sender)
      (existing-account (map-get? accounts account))
    )
    (asserts! (is-none existing-account) err-already-exists)
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    
    (map-set accounts
      account
      {
        balance: u0,
        total-deposited: u0,
        total-withdrawn: u0,
        account-created-at: stacks-block-height,
        last-interaction: stacks-block-height,
        interest-earned: u0,
        is-active: true
      }
    )
    
    (map-set account-metadata
      account
      {
        account-id: (var-get account-counter),
        privacy-enabled: privacy-enabled,
        notification-enabled: true
      }
    )
    
    (var-set account-counter (+ (var-get account-counter) u1))
    (ok true)
  )
)

(define-public (deposit (amount uint))
  (let
    (
      (account tx-sender)
      (existing-account (map-get? accounts account))
      (deposit-count (default-to u0 (map-get? deposit-counters account)))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (>= amount min-deposit-amount) err-minimum-deposit)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Create account if it doesn't exist
    (if (is-none existing-account)
      (try! (create-account false))
      true
    )
    
    ;; Update interest before deposit
    (update-account-interest account)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (let
      (
        (account-data (unwrap! (map-get? accounts account) err-account-not-found))
      )
      ;; Update account balance
      (map-set accounts
        account
        (merge account-data {
          balance: (+ (get balance account-data) amount),
          total-deposited: (+ (get total-deposited account-data) amount),
          last-interaction: stacks-block-height
        })
      )
      
      ;; Record deposit history
      (map-set deposit-history
        { account: account, deposit-id: deposit-count }
        {
          amount: amount,
          timestamp: stacks-block-height,
          block-height: stacks-block-height
        }
      )
      
      (map-set deposit-counters account (+ deposit-count u1))
      (var-set total-deposits (+ (var-get total-deposits) amount))
      (ok true)
    )
  )
)

(define-public (withdraw (amount uint))
  (let
    (
      (account tx-sender)
      (account-data (unwrap! (map-get? accounts account) err-account-not-found))
      (withdrawal-count (default-to u0 (map-get? withdrawal-counters account)))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount max-withdrawal-amount) err-withdrawal-limit)
    (asserts! (get is-active account-data) err-unauthorized)
    
    ;; Update interest before withdrawal
    (update-account-interest account)
    
    (let
      (
        (updated-account (unwrap! (map-get? accounts account) err-account-not-found))
        (current-balance (get balance updated-account))
      )
      (asserts! (>= current-balance amount) err-insufficient-balance)
      
      ;; Transfer STX from contract to user
      (try! (as-contract (stx-transfer? amount tx-sender account)))
      
      ;; Update account balance
      (map-set accounts
        account
        (merge updated-account {
          balance: (- current-balance amount),
          total-withdrawn: (+ (get total-withdrawn updated-account) amount),
          last-interaction: stacks-block-height
        })
      )
      
      ;; Record withdrawal history
      (map-set withdrawal-history
        { account: account, withdrawal-id: withdrawal-count }
        {
          amount: amount,
          timestamp: stacks-block-height,
          block-height: stacks-block-height
        }
      )
      
      (map-set withdrawal-counters account (+ withdrawal-count u1))
      (var-set total-withdrawals (+ (var-get total-withdrawals) amount))
      (ok true)
    )
  )
)

(define-public (update-privacy-settings (privacy-enabled bool))
  (let
    (
      (account tx-sender)
      (metadata (unwrap! (map-get? account-metadata account) err-account-not-found))
    )
    (map-set account-metadata
      account
      (merge metadata { privacy-enabled: privacy-enabled })
    )
    (ok true)
  )
)

(define-public (toggle-notifications (enabled bool))
  (let
    (
      (account tx-sender)
      (metadata (unwrap! (map-get? account-metadata account) err-account-not-found))
    )
    (map-set account-metadata
      account
      (merge metadata { notification-enabled: enabled })
    )
    (ok true)
  )
)

(define-public (close-account)
  (let
    (
      (account tx-sender)
      (account-data (unwrap! (map-get? accounts account) err-account-not-found))
    )
    (asserts! (is-eq (get balance account-data) u0) err-insufficient-balance)
    
    (map-set accounts
      account
      (merge account-data { is-active: false })
    )
    (ok true)
  )
)

;; Admin Functions

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; title: savings-router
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

