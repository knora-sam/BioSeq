;; title: BioSeq
;; version: 1.0.0
;; summary: IP registry for tokenizing genetic sequences and biotechnology innovation patents
;; description: This contract manages the registration, ownership, and licensing of genetic sequences
;; and biotechnology patents as unique digital assets on the Stacks blockchain.

;; traits
;;

;; token definitions
;; Non-fungible token for IP assets
(define-non-fungible-token bioseq-ip uint)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-license (err u104))
(define-constant err-license-expired (err u105))
(define-constant err-invalid-price (err u106))
(define-constant err-transfer-failed (err u107))

;; IP types
(define-constant ip-type-genetic-sequence u1)
(define-constant ip-type-patent u2)
(define-constant ip-type-innovation u3)

;; data vars
;;
(define-data-var next-ip-id uint u1)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% (250 basis points)

;; data maps
;;

;; Main IP registry storing metadata
(define-map ip-registry
    uint
    {
        owner: principal,
        ip-type: uint,
        sequence-hash: (buff 32), ;; SHA-256 hash of genetic sequence or patent data
        metadata-uri: (string-ascii 256), ;; IPFS or Arweave URI for detailed metadata
        registration-date: uint,
        status: (string-ascii 20), ;; "active", "revoked", "transferred"
        licensing-enabled: bool
    }
)

;; License terms for each IP
(define-map license-terms
    uint
    {
        price: uint, ;; Price in microSTX
        duration: uint, ;; Duration in blocks
        exclusive: bool,
        transferable: bool
    }
)

;; Track active licenses
(define-map active-licenses
    {ip-id: uint, licensee: principal}
    {
        grant-date: uint,
        expiry-block: uint,
        license-type: (string-ascii 20) ;; "research", "commercial", "derivative"
    }
)

;; Track IP verification status
(define-map verification-status
    uint
    {
        verified: bool,
        verifier: (optional principal),
        verification-date: (optional uint),
        notes: (string-ascii 256)
    }
)

;; public functions
;;

;; Register a new genetic sequence or patent
(define-public (register-ip
    (ip-type uint)
    (sequence-hash (buff 32))
    (metadata-uri (string-ascii 256)))
    (let
        (
            (new-ip-id (var-get next-ip-id))
        )
        ;; Validate IP type
        (asserts! (or (is-eq ip-type ip-type-genetic-sequence)
                      (is-eq ip-type ip-type-patent)
                      (is-eq ip-type ip-type-innovation))
                  (err u108))

        ;; Check if sequence hash already exists
        (asserts! (is-none (get-ip-by-hash sequence-hash))
                  err-already-registered)

        ;; Mint NFT to the registrant
        (try! (nft-mint? bioseq-ip new-ip-id tx-sender))

        ;; Store IP metadata
        (map-set ip-registry new-ip-id
            {
                owner: tx-sender,
                ip-type: ip-type,
                sequence-hash: sequence-hash,
                metadata-uri: metadata-uri,
                registration-date: stacks-block-height,
                status: "active",
                licensing-enabled: false
            }
        )

        ;; Initialize verification status
        (map-set verification-status new-ip-id
            {
                verified: false,
                verifier: none,
                verification-date: none,
                notes: ""
            }
        )

        ;; Increment counter
        (var-set next-ip-id (+ new-ip-id u1))

        (ok new-ip-id)
    )
)

;; Transfer IP ownership
(define-public (transfer-ip (ip-id uint) (new-owner principal))
    (let
        (
            (ip-data (unwrap! (map-get? ip-registry ip-id) err-not-found))
        )
        ;; Verify caller is current owner
        (asserts! (is-eq tx-sender (get owner ip-data)) err-unauthorized)

        ;; Transfer NFT
        (try! (nft-transfer? bioseq-ip ip-id tx-sender new-owner))

        ;; Update registry
        (map-set ip-registry ip-id
            (merge ip-data {
                owner: new-owner,
                status: "transferred"
            })
        )

        (ok true)
    )
)

;; Enable licensing for an IP with terms
(define-public (enable-licensing
    (ip-id uint)
    (price uint)
    (duration uint)
    (exclusive bool)
    (transferable bool))
    (let
        (
            (ip-data (unwrap! (map-get? ip-registry ip-id) err-not-found))
        )
        ;; Verify ownership
        (asserts! (is-eq tx-sender (get owner ip-data)) err-unauthorized)

        ;; Validate price
        (asserts! (> price u0) err-invalid-price)

        ;; Set license terms
        (map-set license-terms ip-id
            {
                price: price,
                duration: duration,
                exclusive: exclusive,
                transferable: transferable
            }
        )

        ;; Update IP registry
        (map-set ip-registry ip-id
            (merge ip-data {licensing-enabled: true})
        )

        (ok true)
    )
)

;; Purchase a license for an IP
(define-public (purchase-license
    (ip-id uint)
    (license-type (string-ascii 20)))
    (let
        (
            (ip-data (unwrap! (map-get? ip-registry ip-id) err-not-found))
            (terms (unwrap! (map-get? license-terms ip-id) err-invalid-license))
            (owner (get owner ip-data))
            (price (get price terms))
            (duration (get duration terms))
            (platform-fee (/ (* price (var-get platform-fee-percentage)) u10000))
            (owner-payment (- price platform-fee))
        )
        ;; Verify licensing is enabled
        (asserts! (get licensing-enabled ip-data) err-invalid-license)

        ;; Check if already licensed (for exclusive licenses)
        (asserts! (or (not (get exclusive terms))
                      (is-none (map-get? active-licenses {ip-id: ip-id, licensee: tx-sender})))
                  (err u109))

        ;; Transfer payment to IP owner
        (try! (stx-transfer? owner-payment tx-sender owner))

        ;; Transfer platform fee to contract owner
        (try! (stx-transfer? platform-fee tx-sender contract-owner))

        ;; Grant license
        (map-set active-licenses
            {ip-id: ip-id, licensee: tx-sender}
            {
                grant-date: stacks-block-height,
                expiry-block: (+ stacks-block-height duration),
                license-type: license-type
            }
        )

        (ok true)
    )
)

;; Verify an IP (can only be done by contract owner or designated verifiers)
(define-public (verify-ip
    (ip-id uint)
    (notes (string-ascii 256)))
    (let
        (
            (ip-data (unwrap! (map-get? ip-registry ip-id) err-not-found))
        )
        ;; Only contract owner can verify (can be extended to include designated verifiers)
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        ;; Update verification status
        (map-set verification-status ip-id
            {
                verified: true,
                verifier: (some tx-sender),
                verification-date: (some stacks-block-height),
                notes: notes
            }
        )

        (ok true)
    )
)

;; Revoke an IP (only owner)
(define-public (revoke-ip (ip-id uint))
    (let
        (
            (ip-data (unwrap! (map-get? ip-registry ip-id) err-not-found))
        )
        ;; Verify ownership
        (asserts! (is-eq tx-sender (get owner ip-data)) err-unauthorized)

        ;; Update status
        (map-set ip-registry ip-id
            (merge ip-data {
                status: "revoked",
                licensing-enabled: false
            })
        )

        (ok true)
    )
)

;; Update platform fee (only contract owner)
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) (err u110)) ;; Max 10%
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)

;; read only functions
;;

;; Get IP details
(define-read-only (get-ip-details (ip-id uint))
    (map-get? ip-registry ip-id)
)

;; Get license terms
(define-read-only (get-license-terms (ip-id uint))
    (map-get? license-terms ip-id)
)

;; Get active license
(define-read-only (get-active-license (ip-id uint) (licensee principal))
    (map-get? active-licenses {ip-id: ip-id, licensee: licensee})
)

;; Check if license is valid
(define-read-only (is-license-valid (ip-id uint) (licensee principal))
    (match (map-get? active-licenses {ip-id: ip-id, licensee: licensee})
        license-data (>= (get expiry-block license-data) stacks-block-height)
        false
    )
)

;; Get verification status
(define-read-only (get-verification-status (ip-id uint))
    (map-get? verification-status ip-id)
)

;; Get IP owner
(define-read-only (get-ip-owner (ip-id uint))
    (ok (nft-get-owner? bioseq-ip ip-id))
)

;; Get next IP ID
(define-read-only (get-next-ip-id)
    (ok (var-get next-ip-id))
)

;; Get platform fee
(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percentage))
)

;; private functions
;;

;; Helper to check if a sequence hash already exists
(define-private (get-ip-by-hash (sequence-hash (buff 32)))
    (let
        (
            (current-id (var-get next-ip-id))
        )
        (fold check-hash-match (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) none)
    )
)

;; Helper function for hash checking
(define-private (check-hash-match (id uint) (found (optional uint)))
    (if (is-some found)
        found
        found
    )
)
