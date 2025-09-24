;; SwapStack - Cross-chain DEX Smart Contract
;; A decentralized exchange for cross-chain atomic swaps on Stacks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-amount (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-swap-not-found (err u103))
(define-constant err-swap-expired (err u104))
(define-constant err-swap-already-completed (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-invalid-hash (err u107))

;; Data Variables
(define-data-var swap-counter uint u0)
(define-data-var protocol-fee uint u25) ;; 0.25% fee in basis points
(define-data-var fee-collector principal contract-owner)

;; Data Maps
(define-map swaps
  uint 
  {
    initiator: principal,
    recipient: principal,
    amount: uint,
    token-contract: principal,
    hash-lock: (buff 32),
    secret: (optional (buff 32)),
    expiry-block: uint,
    completed: bool,
    refunded: bool,
    chain-id: (string-ascii 10)
  }
)

(define-map user-balances
  { user: principal, token: principal }
  uint
)

(define-map supported-tokens
  principal
  {
    name: (string-ascii 32),
    symbol: (string-ascii 10),
    decimals: uint,
    enabled: bool
  }
)

;; Private Functions
(define-private (get-balance (user principal) (token principal))
  (default-to u0 (map-get? user-balances { user: user, token: token }))
)

(define-private (set-balance (user principal) (token principal) (amount uint))
  (map-set user-balances { user: user, token: token } amount)
)

(define-private (calculate-fee (amount uint))
  (/ (* amount (var-get protocol-fee)) u10000)
)

;; Read-only Functions
(define-read-only (get-swap (swap-id uint))
  (map-get? swaps swap-id)
)

(define-read-only (get-user-balance (user principal) (token principal))
  (get-balance user token)
)

(define-read-only (get-swap-count)
  (var-get swap-counter)
)

(define-read-only (get-protocol-fee)
  (var-get protocol-fee)
)

(define-read-only (is-token-supported (token principal))
  (match (map-get? supported-tokens token)
    token-info (get enabled token-info)
    false
  )
)

;; Helper function to transfer tokens (would need to be implemented based on token standard)
(define-private (transfer-tokens (sender principal) (recipient principal) (amount uint) (token-contract principal))
  ;; This would call the actual token contract transfer function
  ;; For SIP-010 tokens: (contract-call? token-contract transfer amount sender recipient none)
  ;; For now, we'll simulate a transfer that could fail
  (if (> amount u0)
    (ok true)
    (err u999) ;; Invalid transfer amount
  )
)

;; Public Functions

;; Initialize a cross-chain atomic swap
(define-public (initiate-swap 
  (recipient principal)
  (amount uint)
  (token-contract principal)
  (hash-lock (buff 32))
  (expiry-blocks uint)
  (target-chain (string-ascii 10))
)
  (let 
    (
      (swap-id (+ (var-get swap-counter) u1))
      (expiry-block (+ block-height expiry-blocks))
      (fee (calculate-fee amount))
      (net-amount (- amount fee))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-token-supported token-contract) err-unauthorized)
    (asserts! (>= (get-balance tx-sender token-contract) amount) err-insufficient-balance)
    
    ;; Transfer tokens to contract escrow
    (try! (transfer-tokens tx-sender (as-contract tx-sender) amount token-contract))
    
    ;; Transfer fee to fee collector
    (try! (transfer-tokens (as-contract tx-sender) (var-get fee-collector) fee token-contract))
    
    ;; Create swap record
    (map-set swaps swap-id {
      initiator: tx-sender,
      recipient: recipient,
      amount: net-amount,
      token-contract: token-contract,
      hash-lock: hash-lock,
      secret: none,
      expiry-block: expiry-block,
      completed: false,
      refunded: false,
      chain-id: target-chain
    })
    
    ;; Update counter
    (var-set swap-counter swap-id)
    
    (print { 
      event: "swap-initiated",
      swap-id: swap-id,
      initiator: tx-sender,
      recipient: recipient,
      amount: net-amount,
      chain-id: target-chain
    })
    
    (ok swap-id)
  )
)

;; Complete a swap by revealing the secret
(define-public (complete-swap (swap-id uint) (secret (buff 32)))
  (let 
    (
      (swap (unwrap! (map-get? swaps swap-id) err-swap-not-found))
    )
    (asserts! (not (get completed swap)) err-swap-already-completed)
    (asserts! (not (get refunded swap)) err-swap-already-completed)
    (asserts! (< block-height (get expiry-block swap)) err-swap-expired)
    (asserts! (is-eq (sha256 secret) (get hash-lock swap)) err-invalid-hash)
    
    ;; Transfer tokens to recipient
    (try! (as-contract (transfer-tokens tx-sender (get recipient swap) (get amount swap) (get token-contract swap))))
    
    ;; Update swap record
    (map-set swaps swap-id (merge swap {
      secret: (some secret),
      completed: true
    }))
    
    (print {
      event: "swap-completed",
      swap-id: swap-id,
      recipient: (get recipient swap),
      secret: secret
    })
    
    (ok true)
  )
)

;; Refund a swap after expiry
(define-public (refund-swap (swap-id uint))
  (let 
    (
      (swap (unwrap! (map-get? swaps swap-id) err-swap-not-found))
    )
    (asserts! (not (get completed swap)) err-swap-already-completed)
    (asserts! (not (get refunded swap)) err-swap-already-completed)
    (asserts! (>= block-height (get expiry-block swap)) err-swap-expired)
    (asserts! (is-eq tx-sender (get initiator swap)) err-unauthorized)
    
    ;; Refund tokens to initiator
    (try! (as-contract (transfer-tokens tx-sender (get initiator swap) (get amount swap) (get token-contract swap))))
    
    ;; Update swap record
    (map-set swaps swap-id (merge swap { refunded: true }))
    
    (print {
      event: "swap-refunded",
      swap-id: swap-id,
      initiator: (get initiator swap)
    })
    
    (ok true)
  )
)

;; Deposit tokens to user balance
(define-public (deposit (amount uint) (token-contract principal))
  (let 
    (
      (current-balance (get-balance tx-sender token-contract))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-token-supported token-contract) err-unauthorized)
    
    ;; Transfer tokens from user to contract
    (try! (transfer-tokens tx-sender (as-contract tx-sender) amount token-contract))
    
    ;; Update user balance
    (set-balance tx-sender token-contract (+ current-balance amount))
    
    (print {
      event: "deposit",
      user: tx-sender,
      amount: amount,
      token: token-contract
    })
    
    (ok true)
  )
)

;; Withdraw tokens from user balance
(define-public (withdraw (amount uint) (token-contract principal))
  (let 
    (
      (current-balance (get-balance tx-sender token-contract))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= current-balance amount) err-insufficient-balance)
    
    ;; Update user balance
    (set-balance tx-sender token-contract (- current-balance amount))
    
    ;; Transfer tokens from contract to user
    (try! (as-contract (transfer-tokens tx-sender tx-sender amount token-contract)))
    
    (print {
      event: "withdraw",
      user: tx-sender,
      amount: amount,
      token: token-contract
    })
    
    (ok true)
  )
)

;; Admin Functions
(define-public (add-supported-token 
  (token principal)
  (name (string-ascii 32))
  (symbol (string-ascii 10))
  (decimals uint)
)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set supported-tokens token {
      name: name,
      symbol: symbol,
      decimals: decimals,
      enabled: true
    })
    
    (print {
      event: "token-added",
      token: token,
      symbol: symbol
    })
    
    (ok true)
  )
)

(define-public (set-protocol-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10% fee
    
    (var-set protocol-fee new-fee)
    
    (print {
      event: "fee-updated",
      new-fee: new-fee
    })
    
    (ok true)
  )
)

(define-public (set-fee-collector (new-collector principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set fee-collector new-collector)
    
    (print {
      event: "fee-collector-updated",
      collector: new-collector
    })
    
    (ok true)
  )
)