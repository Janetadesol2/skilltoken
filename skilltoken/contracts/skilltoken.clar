;; Skill Token - Tokenized Hourly Services Marketplace
;; A production-ready smart contract for trading professional time as fungible tokens

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u900))
(define-constant err-not-found (err u901))
(define-constant err-unauthorized (err u902))
(define-constant err-invalid-amount (err u903))
(define-constant err-insufficient-balance (err u904))
(define-constant err-not-active (err u905))
(define-constant err-invalid-price (err u906))
(define-constant err-already-redeemed (err u907))
(define-constant err-invalid-rating (err u908))
(define-constant err-already-rated (err u909))
(define-constant err-session-expired (err u910))

;; Minimum token price (10 STX per hour token)
(define-constant min-token-price u10000000)
;; Session validity (30 days in blocks)
(define-constant session-validity u4320)

;; Data Variables
(define-data-var professional-nonce uint u0)
(define-data-var token-id-nonce uint u0)
(define-data-var session-nonce uint u0)
(define-data-var total-professionals uint u0)
(define-data-var total-tokens-minted uint u0)
(define-data-var total-sessions uint u0)
(define-data-var total-volume uint u0)

;; Professional Profile
(define-map professionals
    uint
    {
        owner: principal,
        name: (string-utf8 100),
        title: (string-utf8 100),
        bio: (string-utf8 500),
        expertise: (string-utf8 200),
        hourly-rate: uint,
        tokens-minted: uint,
        tokens-redeemed: uint,
        total-earned: uint,
        rating-sum: uint,
        rating-count: uint,
        is-active: bool,
        created-at: uint
    }
)

;; Token Balance per holder per professional
(define-map token-balances
    { professional-id: uint, holder: principal }
    uint
)

;; Redemption Sessions
(define-map sessions
    uint
    {
        professional-id: uint,
        client: principal,
        tokens-redeemed: uint,
        session-date: uint,
        status: (string-ascii 20),
        rating: (optional uint),
        review: (optional (string-utf8 300)),
        created-at: uint,
        completed-at: (optional uint)
    }
)

;; Professional lookup by owner
(define-map owner-professional
    principal
    uint
)

;; Token supply per professional
(define-map token-supply
    uint
    uint
)

;; Professional statistics
(define-map professional-stats
    uint
    {
        total-clients: uint,
        total-revenue: uint,
        completed-sessions: uint,
        average-rating: uint,
        total-hours-delivered: uint
    }
)

;; Client tracking
(define-map client-professionals
    { client: principal, professional-id: uint }
    bool
)

;; Read-Only Functions

(define-read-only (get-professional (professional-id uint))
    (ok (map-get? professionals professional-id))
)

(define-read-only (get-professional-by-owner (owner principal))
    (match (map-get? owner-professional owner)
        prof-id (ok (map-get? professionals prof-id))
        (ok none)
    )
)

(define-read-only (get-token-balance (professional-id uint) (holder principal))
    (ok (default-to u0 (map-get? token-balances { professional-id: professional-id, holder: holder })))
)

(define-read-only (get-session (session-id uint))
    (ok (map-get? sessions session-id))
)

(define-read-only (get-token-supply (professional-id uint))
    (ok (default-to u0 (map-get? token-supply professional-id)))
)

(define-read-only (get-professional-stats (professional-id uint))
    (ok (map-get? professional-stats professional-id))
)

(define-read-only (get-platform-stats)
    (ok {
        total-professionals: (var-get total-professionals),
        total-tokens-minted: (var-get total-tokens-minted),
        total-sessions: (var-get total-sessions),
        total-volume: (var-get total-volume)
    })
)

(define-read-only (calculate-average-rating (professional-id uint))
    (let (
        (prof (unwrap! (map-get? professionals professional-id) err-not-found))
        (rating-sum (get rating-sum prof))
        (rating-count (get rating-count prof))
    )
        (if (is-eq rating-count u0)
            (ok u0)
            (ok (/ rating-sum rating-count))
        )
    )
)

;; Private Helper Functions

(define-private (update-client-status (client principal) (professional-id uint))
    (if (default-to false (map-get? client-professionals { client: client, professional-id: professional-id }))
        true
        (begin
            (map-set client-professionals { client: client, professional-id: professional-id } true)
            (let (
                (stats (default-to 
                    { total-clients: u0, total-revenue: u0, completed-sessions: u0, average-rating: u0, total-hours-delivered: u0 }
                    (map-get? professional-stats professional-id)))
            )
                (map-set professional-stats professional-id
                    (merge stats { total-clients: (+ (get total-clients stats) u1) })
                )
            )
            true
        )
    )
)

;; Public Functions

;; Register as a professional
(define-public (register-professional
    (name (string-utf8 100))
    (title (string-utf8 100))
    (bio (string-utf8 500))
    (expertise (string-utf8 200))
    (hourly-rate uint))
    (let (
        (professional-id (+ (var-get professional-nonce) u1))
        (existing-prof (map-get? owner-professional tx-sender))
    )
        (asserts! (is-none existing-prof) err-unauthorized)
        (asserts! (>= hourly-rate min-token-price) err-invalid-price)
        (asserts! (> (len name) u0) err-invalid-amount)
        (asserts! (> (len title) u0) err-invalid-amount)
        
        (map-set professionals professional-id {
            owner: tx-sender,
            name: name,
            title: title,
            bio: bio,
            expertise: expertise,
            hourly-rate: hourly-rate,
            tokens-minted: u0,
            tokens-redeemed: u0,
            total-earned: u0,
            rating-sum: u0,
            rating-count: u0,
            is-active: true,
            created-at: stacks-block-height
        })
        
        (map-set owner-professional tx-sender professional-id)
        
        (map-set professional-stats professional-id {
            total-clients: u0,
            total-revenue: u0,
            completed-sessions: u0,
            average-rating: u0,
            total-hours-delivered: u0
        })
        
        (var-set professional-nonce professional-id)
        (var-set total-professionals (+ (var-get total-professionals) u1))
        
        (ok professional-id)
    )
)

;; Professional mints hour tokens
(define-public (mint-tokens (professional-id uint) (amount uint))
    (let (
        (prof (unwrap! (map-get? professionals professional-id) err-not-found))
        (current-supply (default-to u0 (map-get? token-supply professional-id)))
        (prof-balance (default-to u0 (map-get? token-balances { professional-id: professional-id, holder: tx-sender })))
    )
        (asserts! (is-eq tx-sender (get owner prof)) err-unauthorized)
        (asserts! (get is-active prof) err-not-active)
        (asserts! (> amount u0) err-invalid-amount)
        
        ;; Update token supply
        (map-set token-supply professional-id (+ current-supply amount))
        
        ;; Add tokens to professional's balance
        (map-set token-balances
            { professional-id: professional-id, holder: tx-sender }
            (+ prof-balance amount)
        )
        
        ;; Update professional record
        (map-set professionals professional-id
            (merge prof { tokens-minted: (+ (get tokens-minted prof) amount) })
        )
        
        ;; Update global stats
        (var-set total-tokens-minted (+ (var-get total-tokens-minted) amount))
        
        (ok true)
    )
)

;; Buy hour tokens from professional
(define-public (buy-tokens (professional-id uint) (amount uint))
    (let (
        (prof (unwrap! (map-get? professionals professional-id) err-not-found))
        (seller (get owner prof))
        (hourly-rate (get hourly-rate prof))
        (total-cost (* amount hourly-rate))
        (seller-balance (default-to u0 (map-get? token-balances { professional-id: professional-id, holder: seller })))
        (buyer-balance (default-to u0 (map-get? token-balances { professional-id: professional-id, holder: tx-sender })))
    )
        (asserts! (get is-active prof) err-not-active)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= seller-balance amount) err-insufficient-balance)
        (asserts! (not (is-eq tx-sender seller)) err-unauthorized)
        
        ;; Transfer payment to professional
        (try! (stx-transfer? total-cost tx-sender seller))
        
        ;; Transfer tokens from seller to buyer
        (map-set token-balances
            { professional-id: professional-id, holder: seller }
            (- seller-balance amount)
        )
        
        (map-set token-balances
            { professional-id: professional-id, holder: tx-sender }
            (+ buyer-balance amount)
        )
        
        ;; Update professional earnings
        (map-set professionals professional-id
            (merge prof { total-earned: (+ (get total-earned prof) total-cost) })
        )
        
        ;; Update global stats
        (var-set total-volume (+ (var-get total-volume) total-cost))
        
        (ok true)
    )
)

;; Transfer tokens between holders
(define-public (transfer-tokens (professional-id uint) (amount uint) (recipient principal))
    (let (
        (prof (unwrap! (map-get? professionals professional-id) err-not-found))
        (sender-balance (default-to u0 (map-get? token-balances { professional-id: professional-id, holder: tx-sender })))
        (recipient-balance (default-to u0 (map-get? token-balances { professional-id: professional-id, holder: recipient })))
    )
        (asserts! (get is-active prof) err-not-active)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= sender-balance amount) err-insufficient-balance)
        (asserts! (not (is-eq tx-sender recipient)) err-unauthorized)
        
        (map-set token-balances
            { professional-id: professional-id, holder: tx-sender }
            (- sender-balance amount)
        )
        
        (map-set token-balances
            { professional-id: professional-id, holder: recipient }
            (+ recipient-balance amount)
        )
        
        (ok true)
    )
)

;; Client redeems tokens for a session
(define-public (redeem-tokens (professional-id uint) (amount uint))
    (let (
        (session-id (+ (var-get session-nonce) u1))
        (prof (unwrap! (map-get? professionals professional-id) err-not-found))
        (client-balance (default-to u0 (map-get? token-balances { professional-id: professional-id, holder: tx-sender })))
    )
        (asserts! (get is-active prof) err-not-active)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= client-balance amount) err-insufficient-balance)
        
        ;; Burn tokens
        (map-set token-balances
            { professional-id: professional-id, holder: tx-sender }
            (- client-balance amount)
        )
        
        ;; Create session
        (map-set sessions session-id {
            professional-id: professional-id,
            client: tx-sender,
            tokens-redeemed: amount,
            session-date: stacks-block-height,
            status: "pending",
            rating: none,
            review: none,
            created-at: stacks-block-height,
            completed-at: none
        })
        
        ;; Update professional
        (map-set professionals professional-id
            (merge prof { tokens-redeemed: (+ (get tokens-redeemed prof) amount) })
        )
        
        ;; Update client status
        (update-client-status tx-sender professional-id)
        
        ;; Update global stats
        (var-set session-nonce session-id)
        (var-set total-sessions (+ (var-get total-sessions) u1))
        
        (ok session-id)
    )
)

;; Professional completes session
(define-public (complete-session (session-id uint))
    (let (
        (session (unwrap! (map-get? sessions session-id) err-not-found))
        (professional-id (get professional-id session))
        (prof (unwrap! (map-get? professionals professional-id) err-not-found))
        (stats (unwrap! (map-get? professional-stats professional-id) err-not-found))
        (tokens-redeemed (get tokens-redeemed session))
    )
        (asserts! (is-eq tx-sender (get owner prof)) err-unauthorized)
        (asserts! (is-eq (get status session) "pending") err-already-redeemed)
        
        (map-set sessions session-id
            (merge session {
                status: "completed",
                completed-at: (some stacks-block-height)
            })
        )
        
        ;; Update stats
        (map-set professional-stats professional-id
            (merge stats {
                completed-sessions: (+ (get completed-sessions stats) u1),
                total-hours-delivered: (+ (get total-hours-delivered stats) tokens-redeemed)
            })
        )
        
        (ok true)
    )
)

;; Client rates completed session
(define-public (rate-session (session-id uint) (rating uint) (review (string-utf8 300)))
    (let (
        (session (unwrap! (map-get? sessions session-id) err-not-found))
        (professional-id (get professional-id session))
        (prof (unwrap! (map-get? professionals professional-id) err-not-found))
        (stats (unwrap! (map-get? professional-stats professional-id) err-not-found))
    )
        (asserts! (is-eq tx-sender (get client session)) err-unauthorized)
        (asserts! (is-eq (get status session) "completed") err-not-active)
        (asserts! (is-none (get rating session)) err-already-rated)
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
        
        ;; Update session
        (map-set sessions session-id
            (merge session {
                rating: (some rating),
                review: (some review)
            })
        )
        
        ;; Update professional ratings
        (let (
            (new-rating-sum (+ (get rating-sum prof) rating))
            (new-rating-count (+ (get rating-count prof) u1))
            (new-average (/ new-rating-sum new-rating-count))
        )
            (map-set professionals professional-id
                (merge prof {
                    rating-sum: new-rating-sum,
                    rating-count: new-rating-count
                })
            )
            
            (map-set professional-stats professional-id
                (merge stats { average-rating: new-average })
            )
        )
        
        (ok true)
    )
)

;; Update professional profile
(define-public (update-profile
    (professional-id uint)
    (name (string-utf8 100))
    (title (string-utf8 100))
    (bio (string-utf8 500))
    (expertise (string-utf8 200)))
    (let (
        (prof (unwrap! (map-get? professionals professional-id) err-not-found))
    )
        (asserts! (is-eq tx-sender (get owner prof)) err-unauthorized)
        (asserts! (> (len name) u0) err-invalid-amount)
        (asserts! (> (len title) u0) err-invalid-amount)
        
        (map-set professionals professional-id
            (merge prof {
                name: name,
                title: title,
                bio: bio,
                expertise: expertise
            })
        )
        
        (ok true)
    )
)

;; Update hourly rate
(define-public (update-hourly-rate (professional-id uint) (new-rate uint))
    (let (
        (prof (unwrap! (map-get? professionals professional-id) err-not-found))
    )
        (asserts! (is-eq tx-sender (get owner prof)) err-unauthorized)
        (asserts! (>= new-rate min-token-price) err-invalid-price)
        
        (map-set professionals professional-id
            (merge prof { hourly-rate: new-rate })
        )
        
        (ok true)
    )
)

;; Toggle professional active status
(define-public (toggle-active-status (professional-id uint))
    (let (
        (prof (unwrap! (map-get? professionals professional-id) err-not-found))
    )
        (asserts! (is-eq tx-sender (get owner prof)) err-unauthorized)
        
        (map-set professionals professional-id
            (merge prof { is-active: (not (get is-active prof)) })
        )
        
        (ok (not (get is-active prof)))
    )
)

;; Cancel pending session
(define-public (cancel-session (session-id uint))
    (let (
        (session (unwrap! (map-get? sessions session-id) err-not-found))
        (professional-id (get professional-id session))
        (client (get client session))
        (tokens (get tokens-redeemed session))
        (client-balance (default-to u0 (map-get? token-balances { professional-id: professional-id, holder: client })))
    )
        (asserts! (is-eq tx-sender client) err-unauthorized)
        (asserts! (is-eq (get status session) "pending") err-not-active)
        (asserts! (< (- stacks-block-height (get created-at session)) session-validity) err-session-expired)
        
        ;; Refund tokens
        (map-set token-balances
            { professional-id: professional-id, holder: client }
            (+ client-balance tokens)
        )
        
        ;; Update session
        (map-set sessions session-id
            (merge session { status: "cancelled" })
        )
        
        (ok true)
    )
)