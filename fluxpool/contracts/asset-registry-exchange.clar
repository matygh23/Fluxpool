;; Asset Registry Protocol
;; Version 8: Registry and catalog-focused architecture

;; Registry Authority
(define-constant registry-authority tx-sender)
(define-constant registry-err-permission-denied (err u900))
(define-constant registry-err-asset-unavailable (err u901))
(define-constant registry-err-quantity-invalid (err u902))
(define-constant registry-err-conversion-unfavorable (err u903))
(define-constant registry-err-asset-type-error (err u904))
(define-constant registry-err-registry-failure (err u905))
(define-constant registry-err-catalog-active (err u906))
(define-constant registry-err-catalog-inactive (err u907))

;; Asset Registry Balances
(define-data-var registry-asset-alpha uint u0)
(define-data-var registry-asset-beta uint u0)
(define-data-var registry-ownership-tokens uint u0)
(define-data-var registry-active bool false)

;; Beta Asset Catalog Reference
(define-data-var beta-asset-catalog principal .token)

;; Ownership Token Registry
(define-map ownership-registry principal uint)

;; Registry Transaction Catalog
(define-map transaction-catalog 
  { catalog-entry: uint }
  { 
    registrant: principal,
    alpha-deposited: uint,
    beta-withdrawn: uint,
    alpha-withdrawn: uint,
    beta-deposited: uint,
    catalog-block: uint
  }
)

(define-data-var catalog-entry-sequence uint u0)

;; Registrable Asset Protocol
(define-trait registrable-asset
  (
    (transfer (uint principal principal (optional (buff 34))) (response bool uint))
    (get-name () (response (string-ascii 32) uint))
    (get-symbol () (response (string-ascii 32) uint))
    (get-decimals () (response uint uint))
    (get-balance (principal) (response uint uint))
    (get-total-supply () (response uint uint))
    (get-token-uri () (response (optional (string-utf8 256)) uint))
  )
)

;; Registry Utilities

;; Choose minimum registry allocation
(define-private (min-registry-allocation (alloc-alpha uint) (alloc-beta uint))
  (if (< alloc-alpha alloc-beta) alloc-alpha alloc-beta))

;; Registry Status Queries

(define-read-only (inspect-registry-assets)
  {
    asset-alpha: (var-get registry-asset-alpha),
    asset-beta: (var-get registry-asset-beta)
  }
)

(define-read-only (inspect-ownership-tokens (owner principal))
  (default-to u0 (map-get? ownership-registry owner))
)

(define-read-only (inspect-total-ownership-tokens)
  (var-get registry-ownership-tokens)
)

(define-read-only (inspect-registry-status)
  (var-get registry-active)
)

(define-read-only (inspect-beta-asset-catalog)
  (var-get beta-asset-catalog)
)

;; Registry Conversion Engine (0.3% registry fee)
(define-read-only (calculate-asset-conversion (input-quantity uint) (input-registry uint) (output-registry uint))
  (if (or (is-eq input-quantity u0) (is-eq input-registry u0) (is-eq output-registry u0))
    u0
    (let (
      (adjusted-quantity (* input-quantity u997))
      (conversion-numerator (* adjusted-quantity output-registry))
      (conversion-denominator (+ (* input-registry u1000) adjusted-quantity))
    )
    (/ conversion-numerator conversion-denominator)))
)

(define-read-only (calculate-required-quantity (output-quantity uint) (input-registry uint) (output-registry uint))
  (if (or (is-eq output-quantity u0) (is-eq input-registry u0) (is-eq output-registry u0))
    u0
    (let (
      (required-numerator (* (* input-registry output-quantity) u1000))
      (required-denominator (* (- output-registry output-quantity) u997))
    )
    (+ (/ required-numerator required-denominator) u1)))
)

(define-read-only (calculate-ownership-proportion (asset-quantity uint) (asset-registry uint) (paired-registry uint))
  (if (is-eq asset-registry u0)
    u0
    (/ (* asset-quantity paired-registry) asset-registry))
)

;; Registry Operations

(define-public (create-registry (asset-catalog <registrable-asset>) (alpha-initial uint) (beta-initial uint))
  (let (
    (initial-ownership-tokens (min-registry-allocation alpha-initial beta-initial))
  )
    (asserts! (not (var-get registry-active)) registry-err-catalog-active)
    (asserts! (> alpha-initial u0) registry-err-quantity-invalid)
    (asserts! (> beta-initial u0) registry-err-quantity-invalid)
    (asserts! (> initial-ownership-tokens u0) registry-err-asset-unavailable)
    
    (var-set beta-asset-catalog (contract-of asset-catalog))
    
    (try! (contract-call? asset-catalog transfer beta-initial tx-sender (as-contract tx-sender) none))
    
    (var-set registry-asset-alpha alpha-initial)
    (var-set registry-asset-beta beta-initial)
    (var-set registry-ownership-tokens initial-ownership-tokens)
    (var-set registry-active true)
    
    (map-set ownership-registry tx-sender initial-ownership-tokens)
    
    (ok initial-ownership-tokens)
  )
)

(define-public (register-assets (asset-catalog <registrable-asset>) (alpha-quantity uint) (beta-quantity uint) (min-ownership-tokens uint))
  (let (
    (current-alpha-registry (var-get registry-asset-alpha))
    (current-beta-registry (var-get registry-asset-beta))
    (current-ownership-supply (var-get registry-ownership-tokens))
    (new-ownership-tokens (min-registry-allocation 
                           (/ (* alpha-quantity current-ownership-supply) current-alpha-registry)
                           (/ (* beta-quantity current-ownership-supply) current-beta-registry)))
    (current-owner-tokens (inspect-ownership-tokens tx-sender))
  )
    (asserts! (var-get registry-active) registry-err-catalog-inactive)
    (asserts! (is-eq (contract-of asset-catalog) (var-get beta-asset-catalog)) registry-err-asset-type-error)
    (asserts! (> alpha-quantity u0) registry-err-quantity-invalid)
    (asserts! (> beta-quantity u0) registry-err-quantity-invalid)
    (asserts! (>= new-ownership-tokens min-ownership-tokens) registry-err-conversion-unfavorable)
    
    (try! (contract-call? asset-catalog transfer beta-quantity tx-sender (as-contract tx-sender) none))
    
    (var-set registry-asset-alpha (+ current-alpha-registry alpha-quantity))
    (var-set registry-asset-beta (+ current-beta-registry beta-quantity))
    (var-set registry-ownership-tokens (+ current-ownership-supply new-ownership-tokens))
    
    (map-set ownership-registry tx-sender (+ current-owner-tokens new-ownership-tokens))
    
    (ok new-ownership-tokens)
  )
)

(define-public (deregister-assets (asset-catalog <registrable-asset>) (ownership-token-quantity uint) (min-alpha uint) (min-beta uint))
  (let (
    (current-alpha-registry (var-get registry-asset-alpha))
    (current-beta-registry (var-get registry-asset-beta))
    (current-ownership-supply (var-get registry-ownership-tokens))
    (current-owner-tokens (inspect-ownership-tokens tx-sender))
    (alpha-deregistration (/ (* ownership-token-quantity current-alpha-registry) current-ownership-supply))
    (beta-deregistration (/ (* ownership-token-quantity current-beta-registry) current-ownership-supply))
  )
    (asserts! (var-get registry-active) registry-err-catalog-inactive)
    (asserts! (is-eq (contract-of asset-catalog) (var-get beta-asset-catalog)) registry-err-asset-type-error)
    (asserts! (> ownership-token-quantity u0) registry-err-quantity-invalid)
    (asserts! (>= current-owner-tokens ownership-token-quantity) registry-err-asset-unavailable)
    (asserts! (>= alpha-deregistration min-alpha) registry-err-conversion-unfavorable)
    (asserts! (>= beta-deregistration min-beta) registry-err-conversion-unfavorable)
    
    (var-set registry-asset-alpha (- current-alpha-registry alpha-deregistration))
    (var-set registry-asset-beta (- current-beta-registry beta-deregistration))
    (var-set registry-ownership-tokens (- current-ownership-supply ownership-token-quantity))
    
    (map-set ownership-registry tx-sender (- current-owner-tokens ownership-token-quantity))
    
    (try! (as-contract (stx-transfer? alpha-deregistration tx-sender tx-sender)))
    (try! (as-contract (contract-call? asset-catalog transfer beta-deregistration tx-sender tx-sender none)))
    
    (ok { alpha: alpha-deregistration, beta: beta-deregistration })
  )
)

(define-public (convert-alpha-to-beta (asset-catalog <registrable-asset>) (alpha-input uint) (min-beta-conversion uint))
  (let (
    (current-alpha-registry (var-get registry-asset-alpha))
    (current-beta-registry (var-get registry-asset-beta))
    (beta-conversion (calculate-asset-conversion alpha-input current-alpha-registry current-beta-registry))
    (catalog-entry (var-get catalog-entry-sequence))
  )
    (asserts! (var-get registry-active) registry-err-catalog-inactive)
    (asserts! (is-eq (contract-of asset-catalog) (var-get beta-asset-catalog)) registry-err-asset-type-error)
    (asserts! (> alpha-input u0) registry-err-quantity-invalid)
    (asserts! (>= beta-conversion min-beta-conversion) registry-err-conversion-unfavorable)
    (asserts! (< beta-conversion current-beta-registry) registry-err-asset-unavailable)
    
    (var-set registry-asset-alpha (+ current-alpha-registry alpha-input))
    (var-set registry-asset-beta (- current-beta-registry beta-conversion))
    
    (try! (as-contract (contract-call? asset-catalog transfer beta-conversion tx-sender tx-sender none)))
    
    (map-set transaction-catalog 
      { catalog-entry: catalog-entry }
      { 
        registrant: tx-sender,
        alpha-deposited: alpha-input,
        beta-withdrawn: beta-conversion,
        alpha-withdrawn: u0,
        beta-deposited: u0,
        catalog-block: block-height
      }
    )
    (var-set catalog-entry-sequence (+ catalog-entry u1))
    
    (ok beta-conversion)
  )
)

(define-public (convert-beta-to-alpha (asset-catalog <registrable-asset>) (beta-input uint) (min-alpha-conversion uint))
  (let (
    (current-alpha-registry (var-get registry-asset-alpha))
    (current-beta-registry (var-get registry-asset-beta))
    (alpha-conversion (calculate-asset-conversion beta-input current-beta-registry current-alpha-registry))
    (catalog-entry (var-get catalog-entry-sequence))
  )
    (asserts! (var-get registry-active) registry-err-catalog-inactive)
    (asserts! (is-eq (contract-of asset-catalog) (var-get beta-asset-catalog)) registry-err-asset-type-error)
    (asserts! (> beta-input u0) registry-err-quantity-invalid)
    (asserts! (>= alpha-conversion min-alpha-conversion) registry-err-conversion-unfavorable)
    (asserts! (< alpha-conversion current-alpha-registry) registry-err-asset-unavailable)
    
    (try! (contract-call? asset-catalog transfer beta-input tx-sender (as-contract tx-sender) none))
    
    (var-set registry-asset-alpha (- current-alpha-registry alpha-conversion))
    (var-set registry-asset-beta (+ current-beta-registry beta-input))
    
    (try! (as-contract (stx-transfer? alpha-conversion tx-sender tx-sender)))
    
    (map-set transaction-catalog 
      { catalog-entry: catalog-entry }
      { 
        registrant: tx-sender,
        alpha-deposited: u0,
        beta-withdrawn: u0,
        alpha-withdrawn: alpha-conversion,
        beta-deposited: beta-input,
        catalog-block: block-height
      }
    )
    (var-set catalog-entry-sequence (+ catalog-entry u1))
    
    (ok alpha-conversion)
  )
)