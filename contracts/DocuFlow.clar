;; DocuFlow - Cross-border Shipping Document Verification System
;; Contract for automated customs paperwork processing and cargo release

;; Define the shipment status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-IN-REVIEW u1)
(define-constant STATUS-VERIFIED u2)
(define-constant STATUS-RELEASED u3)

;; Define error codes
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-SHIPMENT-NOT-FOUND u404)
(define-constant ERR-DOCUMENT-NOT-FOUND u405)
(define-constant ERR-INVALID-STATUS u406)
(define-constant ERR-ALL-DOCS-REQUIRED u407)
(define-constant ERR-INVALID-INPUT u408)

;; Data maps
(define-map shipments
  { shipment-id: uint }
  {
    origin: (string-ascii 50),
    destination: (string-ascii 50),
    required-docs: uint,
    verified-docs: uint,
    status: uint,
    cargo-value: uint,
    created-at: uint,
    released-at: (optional uint)
  }
)

(define-map documents
  { shipment-id: uint, doc-id: uint }
  {
    doc-type: (string-ascii 30),
    doc-hash: (buff 32),
    verified: bool,
    verified-at: (optional uint),
    verified-by: (optional principal)
  }
)

(define-map verifiers
  { address: principal }
  { is-verifier: bool }
)

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Initialize a new shipment with parameter validation
(define-public (create-shipment (shipment-id uint) (origin (string-ascii 50)) (destination (string-ascii 50)) (required-docs uint) (cargo-value uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (> required-docs u0) (err ERR-INVALID-STATUS))
    ;; Validate all parameters before use to satisfy clarinet linter
    (asserts! (> shipment-id u0) (err ERR-INVALID-INPUT))
    (asserts! (> cargo-value u0) (err ERR-INVALID-INPUT))
    (map-set shipments
      { shipment-id: shipment-id }
      {
        origin: origin,
        destination: destination,
        required-docs: required-docs,
        verified-docs: u0,
        status: STATUS-PENDING,
        cargo-value: cargo-value,
        created-at: block-height,
        released-at: none
      }
    )
    (ok true)
  )
)

;; Submit a document for a shipment with parameter validation
(define-public (submit-document (shipment-id uint) (doc-id uint) (doc-type (string-ascii 30)) (doc-hash (buff 32)))
  (begin
    (asserts! (is-some (map-get? shipments { shipment-id: shipment-id })) (err ERR-SHIPMENT-NOT-FOUND))
    ;; Validate all parameters before use to satisfy clarinet linter
    (asserts! (> shipment-id u0) (err ERR-INVALID-INPUT))
    (asserts! (> doc-id u0) (err ERR-INVALID-INPUT))
    (map-set documents
      { shipment-id: shipment-id, doc-id: doc-id }
      {
        doc-type: doc-type,
        doc-hash: doc-hash,
        verified: false,
        verified-at: none,
        verified-by: none
      }
    )
    (ok true)
  )
)

;; Add a verifier (only contract owner) with parameter validation
(define-public (add-verifier (address principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    ;; Validate address parameter before use
    (asserts! (not (is-eq address (as-contract tx-sender))) (err ERR-INVALID-INPUT))
    (map-set verifiers { address: address } { is-verifier: true })
    (ok true)
  )
)

;; Verify a document with parameter validation
(define-public (verify-document (shipment-id uint) (doc-id uint))
  (let
    (
      (shipment (unwrap! (map-get? shipments { shipment-id: shipment-id }) (err ERR-SHIPMENT-NOT-FOUND)))
      (document (unwrap! (map-get? documents { shipment-id: shipment-id, doc-id: doc-id }) (err ERR-DOCUMENT-NOT-FOUND)))
      (is-verifier (default-to false (get is-verifier (map-get? verifiers { address: tx-sender }))))
    )
    ;; Validate all parameters before use
    (asserts! (> shipment-id u0) (err ERR-INVALID-INPUT))
    (asserts! (> doc-id u0) (err ERR-INVALID-INPUT))
    (asserts! (or (is-eq tx-sender (var-get contract-owner)) is-verifier) (err ERR-UNAUTHORIZED))
    (asserts! (not (get verified document)) (err ERR-INVALID-STATUS))
    (map-set documents
      { shipment-id: shipment-id, doc-id: doc-id }
      (merge document {
        verified: true,
        verified-at: (some block-height),
        verified-by: (some tx-sender)
      })
    )
    (map-set shipments
      { shipment-id: shipment-id }
      (merge shipment { verified-docs: (+ (get verified-docs shipment) u1) })
    )
    (ok true)
  )
)

;; Release cargo when all documents are verified with parameter validation
(define-public (release-cargo (shipment-id uint))
  (let
    (
      (shipment (unwrap! (map-get? shipments { shipment-id: shipment-id }) (err ERR-SHIPMENT-NOT-FOUND)))
    )
    ;; Validate parameter before use
    (asserts! (> shipment-id u0) (err ERR-INVALID-INPUT))
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (is-eq (get verified-docs shipment) (get required-docs shipment)) (err ERR-ALL-DOCS-REQUIRED))
    (map-set shipments
      { shipment-id: shipment-id }
      (merge shipment {
        status: STATUS-RELEASED,
        released-at: (some block-height)
      })
    )
    (ok true)
  )
)

;; Get shipment details
(define-read-only (get-shipment (shipment-id uint))
  (map-get? shipments { shipment-id: shipment-id })
)

;; Get document details
(define-read-only (get-document (shipment-id uint) (doc-id uint))
  (map-get? documents { shipment-id: shipment-id, doc-id: doc-id })
)

;; Get verification status
(define-read-only (get-verification-status (shipment-id uint))
  (match (map-get? shipments { shipment-id: shipment-id })
    shipment (ok {
      verified-docs: (get verified-docs shipment),
      required-docs: (get required-docs shipment),
      all-verified: (is-eq (get verified-docs shipment) (get required-docs shipment)),
      status: (get status shipment)
    })
    (err ERR-SHIPMENT-NOT-FOUND)
  )
)

;; Check if address is a verifier
(define-read-only (is-verifier-address (address principal))
  (default-to false (get is-verifier (map-get? verifiers { address: address })))
)
