;; Art Provenance Smart Contract
;; Record creation, ownership transfers, and authenticity proofs for digital art
;; Comprehensive digital art provenance and authenticity verification system

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ARTWORK-NOT-FOUND (err u101))
(define-constant ERR-NOT-OWNER (err u102))
(define-constant ERR-ARTIST-NOT-VERIFIED (err u103))
(define-constant ERR-INVALID-SIGNATURE (err u104))
(define-constant ERR-ARTWORK-ALREADY-EXISTS (err u105))
(define-constant ERR-TRANSFER-FAILED (err u106))
(define-constant ERR-INVALID-PRICE (err u107))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u108))
(define-constant ERR-ALREADY-FOR-SALE (err u109))
(define-constant ERR-NOT-FOR-SALE (err u110))
(define-constant ERR-INVALID-METADATA (err u111))

;; Artwork Status
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-TRANSFERRED u2)
(define-constant STATUS-FOR-SALE u3)
(define-constant STATUS-DISPUTED u4)
(define-constant STATUS-DESTROYED u5)

;; Artist Verification Status
(define-constant ARTIST-PENDING u1)
(define-constant ARTIST-VERIFIED u2)
(define-constant ARTIST-REJECTED u3)
(define-constant ARTIST-SUSPENDED u4)

;; Artwork Types
(define-constant TYPE-DIGITAL-ART u1)
(define-constant TYPE-PHOTOGRAPHY u2)
(define-constant TYPE-MUSIC u3)
(define-constant TYPE-VIDEO u4)
(define-constant TYPE-3D-MODEL u5)
(define-constant TYPE-GENERATIVE u6)

;; Platform Configuration
(define-constant MIN-PRICE u1000000) ;; 1 STX minimum
(define-constant PLATFORM-FEE-RATE u250) ;; 2.5% platform fee
(define-constant ROYALTY-RATE u1000) ;; 10% artist royalty

;; Data Variables
(define-data-var artwork-counter uint u0)
(define-data-var artist-counter uint u0)
(define-data-var transfer-counter uint u0)
(define-data-var appraisal-counter uint u0)
(define-data-var platform-revenue uint u0)

;; Verified Artists
(define-map verified-artists
    principal
    {
        name: (string-ascii 64),
        bio: (string-ascii 512),
        website: (optional (string-ascii 128)),
        verification-date: uint,
        status: uint,
        total-artworks: uint,
        total-sales: uint,
        reputation-score: uint, ;; 0-100 scale
        signature-public-key: (buff 33)
    }
)

;; Artworks
(define-map artworks
    uint ;; artwork-id
    {
        title: (string-ascii 128),
        description: (string-ascii 512),
        artist: principal,
        creation-date: uint,
        artwork-type: uint,
        medium: (string-ascii 64),
        dimensions: (optional (string-ascii 32)),
        edition-number: (optional uint),
        total-editions: (optional uint),
        ipfs-hash: (string-ascii 64),
        metadata-uri: (string-ascii 256),
        current-owner: principal,
        status: uint,
        authenticity-hash: (buff 32),
        creation-signature: (buff 65),
        current-price: (optional uint),
        total-transfers: uint,
        last-transfer-date: uint
    }
)

;; Ownership History
(define-map ownership-history
    {artwork-id: uint, transfer-id: uint}
    {
        from-owner: principal,
        to-owner: principal,
        transfer-date: uint,
        transfer-price: (optional uint),
        transfer-type: (string-ascii 32), ;; "mint", "sale", "gift", "auction"
        transaction-hash: (optional (buff 32)),
        platform-fee-paid: uint,
        royalty-paid: uint,
        verified: bool
    }
)

;; Authenticity Proofs
(define-map authenticity-proofs
    uint ;; artwork-id
    {
        creation-proof: (buff 65), ;; Artist signature
        technical-hash: (buff 32), ;; File content hash
        metadata-hash: (buff 32), ;; Metadata hash
        timestamp-proof: uint,
        verification-method: (string-ascii 64),
        verified-by: (list 5 principal), ;; Expert verifiers
        authenticity-score: uint, ;; 0-100 confidence
        last-verification: uint
    }
)

;; Appraisals
(define-map appraisals
    uint ;; appraisal-id
    {
        artwork-id: uint,
        appraiser: principal,
        appraisal-value: uint,
        appraisal-date: uint,
        methodology: (string-ascii 128),
        market-factors: (string-ascii 256),
        condition-notes: (string-ascii 256),
        validity-period: uint, ;; blocks
        confidence-level: uint, ;; 0-100
        appraisal-hash: (buff 32)
    }
)

;; Sales Listings
(define-map sales-listings
    uint ;; artwork-id
    {
        seller: principal,
        price: uint,
        list-date: uint,
        expiry-date: (optional uint),
        sale-type: (string-ascii 32), ;; "fixed", "auction", "offer"
        minimum-bid: (optional uint),
        current-bid: (optional uint),
        highest-bidder: (optional principal),
        reserve-met: bool,
        active: bool
    }
)

;; Expert Verifiers
(define-map expert-verifiers
    principal
    {
        name: (string-ascii 64),
        specialization: (string-ascii 128),
        credentials: (string-ascii 256),
        verification-date: uint,
        verifications-count: uint,
        reputation-score: uint,
        is-active: bool
    }
)

;; Royalty Payments
(define-map royalty-payments
    {artwork-id: uint, payment-id: uint}
    {
        artist: principal,
        amount: uint,
        payment-date: uint,
        sale-price: uint,
        buyer: principal,
        seller: principal
    }
)

;; Collection Series
(define-map collections
    uint ;; collection-id
    {
        name: (string-ascii 128),
        description: (string-ascii 512),
        artist: principal,
        creation-date: uint,
        artwork-count: uint,
        total-supply: (optional uint),
        collection-image: (string-ascii 128),
        verified: bool
    }
)

;; Public Functions

;; Register as verified artist
(define-public (register-artist
    (name (string-ascii 64))
    (bio (string-ascii 512))
    (website (optional (string-ascii 128)))
    (signature-public-key (buff 33))
    )
    (let
        (
            (artist-id (+ (var-get artist-counter) u1))
        )
        ;; Register artist for verification
        (map-set verified-artists tx-sender {
            name: name,
            bio: bio,
            website: website,
            verification-date: stacks-block-height,
            status: ARTIST-PENDING,
            total-artworks: u0,
            total-sales: u0,
            reputation-score: u50, ;; Initial neutral score
            signature-public-key: signature-public-key
        })
        
        (var-set artist-counter artist-id)
        (ok artist-id)
    )
)

;; Verify artist (admin only)
(define-public (verify-artist (artist principal) (notes (string-ascii 256)))
    (let
        (
            (artist-info (unwrap! (map-get? verified-artists artist) ERR-ARTIST-NOT-VERIFIED))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        
        (map-set verified-artists artist
            (merge artist-info {
                status: ARTIST-VERIFIED,
                verification-date: stacks-block-height
            })
        )
        
        (ok true)
    )
)

;; Mint new artwork
(define-public (mint-artwork
    (title (string-ascii 128))
    (description (string-ascii 512))
    (artwork-type uint)
    (medium (string-ascii 64))
    (dimensions (optional (string-ascii 32)))
    (edition-number (optional uint))
    (total-editions (optional uint))
    (ipfs-hash (string-ascii 64))
    (metadata-uri (string-ascii 256))
    (authenticity-hash (buff 32))
    (creation-signature (buff 65))
    )
    (let
        (
            (artwork-id (+ (var-get artwork-counter) u1))
            (artist-info (unwrap! (map-get? verified-artists tx-sender) ERR-ARTIST-NOT-VERIFIED))
            (transfer-id (+ (var-get transfer-counter) u1))
        )
        ;; Validate artist verification
        (asserts! (is-eq (get status artist-info) ARTIST-VERIFIED) ERR-ARTIST-NOT-VERIFIED)
        (asserts! (and (>= artwork-type u1) (<= artwork-type u6)) ERR-INVALID-METADATA)
        
        ;; Create artwork record
        (map-set artworks artwork-id {
            title: title,
            description: description,
            artist: tx-sender,
            creation-date: stacks-block-height,
            artwork-type: artwork-type,
            medium: medium,
            dimensions: dimensions,
            edition-number: edition-number,
            total-editions: total-editions,
            ipfs-hash: ipfs-hash,
            metadata-uri: metadata-uri,
            current-owner: tx-sender,
            status: STATUS-ACTIVE,
            authenticity-hash: authenticity-hash,
            creation-signature: creation-signature,
            current-price: none,
            total-transfers: u0,
            last-transfer-date: stacks-block-height
        })
        
        ;; Record initial ownership (minting)
        (map-set ownership-history {artwork-id: artwork-id, transfer-id: transfer-id} {
            from-owner: tx-sender,
            to-owner: tx-sender,
            transfer-date: stacks-block-height,
            transfer-price: none,
            transfer-type: "mint",
            transaction-hash: none,
            platform-fee-paid: u0,
            royalty-paid: u0,
            verified: true
        })
        
        ;; Create authenticity proof
        (map-set authenticity-proofs artwork-id {
            creation-proof: creation-signature,
            technical-hash: authenticity-hash,
            metadata-hash: (hash160 (unwrap-panic (to-consensus-buff? (concat title description)))),
            timestamp-proof: stacks-block-height,
            verification-method: "artist-signature",
            verified-by: (list tx-sender),
            authenticity-score: u95, ;; High confidence for artist-created
            last-verification: stacks-block-height
        })
        
        ;; Update artist statistics
        (map-set verified-artists tx-sender
            (merge artist-info {
                total-artworks: (+ (get total-artworks artist-info) u1)
            })
        )
        
        ;; Update counters
        (var-set artwork-counter artwork-id)
        (var-set transfer-counter transfer-id)
        
        (ok artwork-id)
    )
)

;; Transfer ownership
(define-public (transfer-artwork
    (artwork-id uint)
    (new-owner principal)
    (transfer-price (optional uint))
    (transfer-type (string-ascii 32))
    )
    (let
        (
            (artwork (unwrap! (map-get? artworks artwork-id) ERR-ARTWORK-NOT-FOUND))
            (artist-info (unwrap! (map-get? verified-artists (get artist artwork)) ERR-ARTIST-NOT-VERIFIED))
            (transfer-id (+ (var-get transfer-counter) u1))
            (platform-fee (match transfer-price price (/ (* price PLATFORM-FEE-RATE) u10000) u0))
            (royalty-fee (match transfer-price price (/ (* price ROYALTY-RATE) u10000) u0))
        )
        ;; Validate ownership and authorization
        (asserts! (is-eq (get current-owner artwork) tx-sender) ERR-NOT-OWNER)
        (asserts! (is-eq (get status artwork) STATUS-ACTIVE) ERR-TRANSFER-FAILED)
        
        ;; Handle payment if there's a price
        (match transfer-price
            price
            (begin
                (asserts! (>= price MIN-PRICE) ERR-INVALID-PRICE)
                (try! (stx-transfer? price new-owner tx-sender))
                (try! (stx-transfer? platform-fee new-owner (as-contract tx-sender)))
                (try! (stx-transfer? royalty-fee new-owner (get artist artwork)))
            )
            true
        )
        
        ;; Update artwork ownership
        (map-set artworks artwork-id
            (merge artwork {
                current-owner: new-owner,
                total-transfers: (+ (get total-transfers artwork) u1),
                last-transfer-date: stacks-block-height,
                current-price: transfer-price
            })
        )
        
        ;; Record ownership transfer
        (map-set ownership-history {artwork-id: artwork-id, transfer-id: transfer-id} {
            from-owner: tx-sender,
            to-owner: new-owner,
            transfer-date: stacks-block-height,
            transfer-price: transfer-price,
            transfer-type: transfer-type,
            transaction-hash: none,
            platform-fee-paid: platform-fee,
            royalty-paid: royalty-fee,
            verified: true
        })
        
        ;; Record royalty payment if applicable
        (match transfer-price
            price
            (if (> royalty-fee u0)
                (map-set royalty-payments {artwork-id: artwork-id, payment-id: transfer-id} {
                    artist: (get artist artwork),
                    amount: royalty-fee,
                    payment-date: stacks-block-height,
                    sale-price: price,
                    buyer: new-owner,
                    seller: tx-sender
                })
                true
            )
            true
        )
        
        ;; Update platform revenue
        (var-set platform-revenue (+ (var-get platform-revenue) platform-fee))
        
        ;; Update artist sales if price was paid
        (match transfer-price
            price
            (map-set verified-artists (get artist artwork)
                (merge artist-info {
                    total-sales: (+ (get total-sales artist-info) u1)
                })
            )
            true
        )
        
        ;; Update counter
        (var-set transfer-counter transfer-id)
        
        (ok transfer-id)
    )
)

;; List artwork for sale
(define-public (list-for-sale
    (artwork-id uint)
    (price uint)
    (sale-type (string-ascii 32))
    (expiry-blocks (optional uint))
    )
    (let
        (
            (artwork (unwrap! (map-get? artworks artwork-id) ERR-ARTWORK-NOT-FOUND))
            (expiry-date (match expiry-blocks blocks (some (+ stacks-block-height blocks)) none))
        )
        ;; Validate ownership and listing
        (asserts! (is-eq (get current-owner artwork) tx-sender) ERR-NOT-OWNER)
        (asserts! (>= price MIN-PRICE) ERR-INVALID-PRICE)
        (asserts! (is-none (map-get? sales-listings artwork-id)) ERR-ALREADY-FOR-SALE)
        
        ;; Create sales listing
        (map-set sales-listings artwork-id {
            seller: tx-sender,
            price: price,
            list-date: stacks-block-height,
            expiry-date: expiry-date,
            sale-type: sale-type,
            minimum-bid: (if (is-eq sale-type "auction") (some price) none),
            current-bid: none,
            highest-bidder: none,
            reserve-met: (if (is-eq sale-type "auction") false true),
            active: true
        })
        
        ;; Update artwork status
        (map-set artworks artwork-id
            (merge artwork {
                status: STATUS-FOR-SALE,
                current-price: (some price)
            })
        )
        
        (ok true)
    )
)

;; Purchase artwork
(define-public (purchase-artwork (artwork-id uint))
    (let
        (
            (artwork (unwrap! (map-get? artworks artwork-id) ERR-ARTWORK-NOT-FOUND))
            (listing (unwrap! (map-get? sales-listings artwork-id) ERR-NOT-FOR-SALE))
        )
        ;; Validate sale conditions
        (asserts! (get active listing) ERR-NOT-FOR-SALE)
        (asserts! (is-eq (get sale-type listing) "fixed") ERR-TRANSFER-FAILED)
        
        ;; Process purchase
        (try! (transfer-artwork artwork-id tx-sender (some (get price listing)) "sale"))
        
        ;; Remove from sale
        (map-delete sales-listings artwork-id)
        
        ;; Update artwork status
        (map-set artworks artwork-id
            (merge artwork {
                status: STATUS-ACTIVE
            })
        )
        
        (ok true)
    )
)

;; Add professional appraisal
(define-public (add-appraisal
    (artwork-id uint)
    (appraisal-value uint)
    (methodology (string-ascii 128))
    (market-factors (string-ascii 256))
    (condition-notes (string-ascii 256))
    (validity-blocks uint)
    (confidence-level uint)
    )
    (let
        (
            (artwork (unwrap! (map-get? artworks artwork-id) ERR-ARTWORK-NOT-FOUND))
            (appraiser (unwrap! (map-get? expert-verifiers tx-sender) ERR-NOT-AUTHORIZED))
            (appraisal-id (+ (var-get appraisal-counter) u1))
        )
        ;; Validate appraiser authorization
        (asserts! (get is-active appraiser) ERR-NOT-AUTHORIZED)
        (asserts! (<= confidence-level u100) ERR-INVALID-METADATA)
        
        ;; Create appraisal record
        (map-set appraisals appraisal-id {
            artwork-id: artwork-id,
            appraiser: tx-sender,
            appraisal-value: appraisal-value,
            appraisal-date: stacks-block-height,
            methodology: methodology,
            market-factors: market-factors,
            condition-notes: condition-notes,
            validity-period: validity-blocks,
            confidence-level: confidence-level,
            appraisal-hash: (hash160 (unwrap-panic (to-consensus-buff? (concat methodology market-factors))))
        })
        
        ;; Update appraiser statistics
        (map-set expert-verifiers tx-sender
            (merge appraiser {
                verifications-count: (+ (get verifications-count appraiser) u1)
            })
        )
        
        ;; Update counter
        (var-set appraisal-counter appraisal-id)
        
        (ok appraisal-id)
    )
)

;; Private Functions

;; Calculate platform fee
(define-private (calculate-platform-fee (amount uint))
    (/ (* amount PLATFORM-FEE-RATE) u10000)
)

;; Calculate royalty fee
(define-private (calculate-royalty-fee (amount uint))
    (/ (* amount ROYALTY-RATE) u10000)
)

;; Read-Only Functions

;; Get artwork details
(define-read-only (get-artwork (artwork-id uint))
    (map-get? artworks artwork-id)
)

;; Get artist info
(define-read-only (get-artist-info (artist principal))
    (map-get? verified-artists artist)
)

;; Get ownership history
(define-read-only (get-ownership-record (artwork-id uint) (transfer-id uint))
    (map-get? ownership-history {artwork-id: artwork-id, transfer-id: transfer-id})
)

;; Get authenticity proof
(define-read-only (get-authenticity-proof (artwork-id uint))
    (map-get? authenticity-proofs artwork-id)
)

;; Get sales listing
(define-read-only (get-sales-listing (artwork-id uint))
    (map-get? sales-listings artwork-id)
)

;; Get appraisal
(define-read-only (get-appraisal (appraisal-id uint))
    (map-get? appraisals appraisal-id)
)

;; Get expert verifier info
(define-read-only (get-verifier-info (verifier principal))
    (map-get? expert-verifiers verifier)
)

;; Get platform statistics
(define-read-only (get-platform-stats)
    {
        total-artworks: (var-get artwork-counter),
        total-artists: (var-get artist-counter),
        total-transfers: (var-get transfer-counter),
        total-appraisals: (var-get appraisal-counter),
        platform-revenue: (var-get platform-revenue)
    }
)

;; Check if artwork exists
(define-read-only (artwork-exists (artwork-id uint))
    (is-some (map-get? artworks artwork-id))
)

;; Check current owner
(define-read-only (is-current-owner (artwork-id uint) (owner principal))
    (match (map-get? artworks artwork-id)
        artwork (is-eq (get current-owner artwork) owner)
        false
    )
)

;; Calculate fees for transaction
(define-read-only (calculate-transaction-fees (amount uint))
    {
        platform-fee: (calculate-platform-fee amount),
        royalty-fee: (calculate-royalty-fee amount),
        total-fees: (+ (calculate-platform-fee amount) (calculate-royalty-fee amount))
    }
)
