(define-trait sip-010-trait
    (
        (transfer (uint principal principal (optional (buff 34))) (response bool uint))
        (get-name () (response (string-ascii 32) uint))
        (get-symbol () (response (string-ascii 10) uint))
        (get-decimals () (response uint uint))
        (get-balance (principal) (response uint uint))
        (get-total-supply () (response uint uint))
        (get-token-uri () (response (optional (string-utf8 256)) uint))
    )
)

(define-fungible-token community-coin)

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-INVALID-MERCHANT (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-BASKET-EMPTY (err u104))
(define-constant ERR-REDEMPTION-FAILED (err u105))

(define-data-var token-name (string-ascii 32) "Community Coin")
(define-data-var token-symbol (string-ascii 10) "COMM")
(define-data-var token-decimals uint u6)

(define-map merchants principal bool)
(define-map basket-assets 
    { asset: (string-ascii 32) }
    { weight: uint, value: uint, last-updated: uint }
)

(define-data-var total-basket-value uint u0)
(define-data-var redemption-rate uint u1000000)
(define-data-var issuance-enabled bool true)

(define-public (get-name)
    (ok (var-get token-name))
)

(define-public (get-symbol)
    (ok (var-get token-symbol))
)

(define-public (get-decimals)
    (ok (var-get token-decimals))
)

(define-public (get-balance (who principal))
    (ok (ft-get-balance community-coin who))
)

(define-public (get-total-supply)
    (ok (ft-get-supply community-coin))
)

(define-public (get-token-uri)
    (ok none)
)

(define-public (transfer (amount uint) (from principal) (to principal) (memo (optional (buff 34))))
    (begin
        (asserts! (or (is-eq from tx-sender) (is-eq from contract-caller)) ERR-INSUFFICIENT-BALANCE)
        (ft-transfer? community-coin amount from to)
    )
)

(define-public (register-merchant (merchant principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (ok (map-set merchants merchant true))
    )
)

(define-public (remove-merchant (merchant principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (ok (map-delete merchants merchant))
    )
)

(define-public (add-basket-asset (asset (string-ascii 32)) (weight uint) (value uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (> weight u0) ERR-INVALID-AMOUNT)
        (asserts! (> value u0) ERR-INVALID-AMOUNT)
        (map-set basket-assets 
            { asset: asset }
            { weight: weight, value: value, last-updated: stacks-block-height }
        )
        (update-basket-value)
    )
)

(define-public (update-basket-asset (asset (string-ascii 32)) (new-value uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (> new-value u0) ERR-INVALID-AMOUNT)
        (match (map-get? basket-assets { asset: asset })
            existing-asset
            (begin
                (map-set basket-assets 
                    { asset: asset }
                    { 
                        weight: (get weight existing-asset), 
                        value: new-value, 
                        last-updated: stacks-block-height 
                    }
                )
                (update-basket-value)
            )
            ERR-BASKET-EMPTY
        )
    )
)

(define-public (issue-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (var-get issuance-enabled) ERR-INVALID-AMOUNT)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (ft-mint? community-coin amount recipient)
    )
)

(define-public (redeem-tokens (amount uint))
    (let ((caller-balance (ft-get-balance community-coin tx-sender)))
        (asserts! (>= caller-balance amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> (var-get total-basket-value) u0) ERR-BASKET-EMPTY)
        (try! (ft-burn? community-coin amount tx-sender))
        (ok true)
    )
)

(define-public (merchant-settlement (merchant principal) (amount uint) (description (string-ascii 256)))
    (begin
        (asserts! (default-to false (map-get? merchants merchant)) ERR-INVALID-MERCHANT)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-transfer? community-coin amount tx-sender merchant))
        (print { 
            event: "merchant-settlement", 
            merchant: merchant, 
            customer: tx-sender, 
            amount: amount, 
            description: description,
            block-height: stacks-block-height
        })
        (ok true)
    )
)

(define-public (toggle-issuance)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (ok (var-set issuance-enabled (not (var-get issuance-enabled))))
    )
)

(define-private (update-basket-value)
    (let ((new-total u1000000))
        (var-set total-basket-value new-total)
        (var-set redemption-rate (/ new-total (if (> (ft-get-supply community-coin) u0) (ft-get-supply community-coin) u1)))
        (ok true)
    )
)

(define-read-only (is-merchant (account principal))
    (default-to false (map-get? merchants account))
)

(define-read-only (get-basket-asset (asset (string-ascii 32)))
    (map-get? basket-assets { asset: asset })
)

(define-read-only (get-redemption-rate)
    (var-get redemption-rate)
)

(define-read-only (get-basket-value)
    (var-get total-basket-value)
)

(define-read-only (is-issuance-enabled)
    (var-get issuance-enabled)
)


(define-constant ERR-FEE-TOO-HIGH (err u106))
(define-constant ERR-INSUFFICIENT-POOL (err u107))
(define-constant ERR-NO-REWARDS (err u108))

(define-data-var fee-rate uint u25)
(define-data-var fee-pool-balance uint u0)

(define-map reward-allocations principal uint)

(define-public (set-fee-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (<= new-rate u1000) ERR-FEE-TOO-HIGH)
        (ok (var-set fee-rate new-rate))
    )
)

(define-public (merchant-settlement-with-fee (merchant principal) (amount uint) (description (string-ascii 256)))
    (let (
        (fee-amount (/ (* amount (var-get fee-rate)) u10000))
        (net-amount (- amount fee-amount))
    )
        (asserts! (default-to false (map-get? merchants merchant)) ERR-INVALID-MERCHANT)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-transfer? community-coin fee-amount tx-sender (as-contract tx-sender)))
        (try! (ft-transfer? community-coin net-amount tx-sender merchant))
        (var-set fee-pool-balance (+ (var-get fee-pool-balance) fee-amount))
        (print { 
            event: "merchant-settlement-with-fee", 
            merchant: merchant, 
            customer: tx-sender, 
            gross-amount: amount,
            fee: fee-amount,
            net-amount: net-amount,
            description: description,
            block-height: stacks-block-height
        })
        (ok true)
    )
)

(define-public (allocate-rewards (recipient principal) (reward-amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (<= reward-amount (var-get fee-pool-balance)) ERR-INSUFFICIENT-POOL)
        (asserts! (> reward-amount u0) ERR-INVALID-AMOUNT)
        (map-set reward-allocations recipient 
            (+ (default-to u0 (map-get? reward-allocations recipient)) reward-amount)
        )
        (var-set fee-pool-balance (- (var-get fee-pool-balance) reward-amount))
        (ok true)
    )
)

(define-public (claim-rewards)
    (let ((claimable (default-to u0 (map-get? reward-allocations tx-sender))))
        (asserts! (> claimable u0) ERR-NO-REWARDS)
        (map-delete reward-allocations tx-sender)
        (as-contract (ft-transfer? community-coin claimable tx-sender (unwrap-panic (get-sender))))
    )
)

(define-read-only (get-fee-rate)
    (var-get fee-rate)
)

(define-read-only (get-fee-pool-balance)
    (var-get fee-pool-balance)
)

(define-read-only (get-claimable-rewards (account principal))
    (default-to u0 (map-get? reward-allocations account))
)

(define-private (get-sender)
    (ok tx-sender)
)

(define-constant ERR-VELOCITY-EXCEEDED (err u109))
(define-constant ERR-LIMIT-INVALID (err u110))

(define-data-var velocity-window uint u144)
(define-data-var max-velocity-amount uint u10000000000)
(define-data-var velocity-enabled bool true)

(define-map user-velocity-tracker
    { user: principal, window-start: uint }
    { amount-spent: uint, last-tx-block: uint }
)

(define-public (set-velocity-limit (new-limit uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (> new-limit u0) ERR-LIMIT-INVALID)
        (ok (var-set max-velocity-amount new-limit))
    )
)

(define-public (set-velocity-window (blocks uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (> blocks u0) ERR-LIMIT-INVALID)
        (ok (var-set velocity-window blocks))
    )
)

(define-public (toggle-velocity-tracking)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (ok (var-set velocity-enabled (not (var-get velocity-enabled))))
    )
)

(define-private (check-and-update-velocity (user principal) (amount uint))
    (let (
        (current-block stacks-block-height)
        (window-size (var-get velocity-window))
        (window-start (- current-block (mod current-block window-size)))
        (existing-data (map-get? user-velocity-tracker { user: user, window-start: window-start }))
        (current-spent (default-to u0 (get amount-spent existing-data)))
        (new-total (+ current-spent amount))
    )
        (if (var-get velocity-enabled)
            (begin
                (asserts! (<= new-total (var-get max-velocity-amount)) ERR-VELOCITY-EXCEEDED)
                (map-set user-velocity-tracker
                    { user: user, window-start: window-start }
                    { amount-spent: new-total, last-tx-block: current-block }
                )
                (ok true)
            )
            (ok true)
        )
    )
)

(define-read-only (get-user-velocity (user principal))
    (let (
        (current-block stacks-block-height)
        (window-size (var-get velocity-window))
        (window-start (- current-block (mod current-block window-size)))
    )
        (default-to { amount-spent: u0, last-tx-block: u0 }
            (map-get? user-velocity-tracker { user: user, window-start: window-start }))
    )
)

(define-read-only (get-velocity-config)
    (ok {
        window: (var-get velocity-window),
        max-amount: (var-get max-velocity-amount),
        enabled: (var-get velocity-enabled)
    })
)