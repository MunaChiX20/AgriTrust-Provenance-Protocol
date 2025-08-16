;; agri-trust-protocol
;; This contract allows for the tracking of agricultural products through the supply chain.
;; Farmers can register, mint unique product batches as NFTs, and transfer them to distributors and retailers.
;; This creates a transparent and verifiable record of a product's journey.

;; --- Constants and Errors ---
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-FARM-NOT-FOUND (err u101))
(define-constant ERR-PRODUCT-NOT-FOUND (err u102))
(define-constant ERR-ALREADY-REGISTERED (err u103))
(define-constant ERR-INVALID-PARTICIPANT-TYPE (err u104))
(define-constant ERR-CUSTODY-CHAIN-BROKEN (err u105))
(define-constant ERR-EMPTY-METADATA-URI (err u106))
(define-constant ERR-CUSTODY-UPDATE-FAILED (err u107))

;; --- Data Storage ---

;; Stores the role of each participant (e.g., "farmer", "distributor", "retailer")
(define-map participant-roles principal (string-ascii 12))

;; A map to store details about registered farms.
(define-map farms principal {
  name: (string-ascii 50),
  location: (string-ascii 100),
  certification: (string-ascii 50)
})

;; A map to track custody history for each product batch NFT.
(define-map custody-history uint (list 20 { custodian: principal, timestamp: uint }))

;; --- Non-Fungible Token for Product Batches ---
(define-non-fungible-token agri-batch uint)

;; The last token ID issued.
(define-data-var last-token-id uint u0)

;; --- Private Functions ---

;; Helper function to add a custody event to a product's history.
(define-private (add-custody-event (token-id uint) (new-custodian principal))
  (let ((current-history (get-history token-id)))
    (match (as-max-len? (append current-history { custodian: new-custodian, timestamp: block-height }) u20)
      updated-history (begin
        (map-set custody-history token-id updated-history)
        (ok true)
      )
      ERR-CUSTODY-UPDATE-FAILED
    )
  )
)

;; Helper function to get the custody history of a product.
(define-private (get-history (token-id uint))
  (default-to (list) (map-get? custody-history token-id))
)

;; Helper function to validate participant role
(define-private (is-valid-role (role (string-ascii 12)))
  (or (is-eq role "farmer")
      (or (is-eq role "distributor") 
          (is-eq role "retailer"))))

;; Helper function to validate string input is not empty
(define-private (is-valid-string (input (string-ascii 256)))
  (> (len input) u0))

;; Helper function to sanitize and validate participant name
(define-private (validate-name (name (string-ascii 50)))
  (and (> (len name) u0) (<= (len name) u50)))

;; Helper function to sanitize and validate location
(define-private (validate-location (location (string-ascii 100)))
  (and (> (len location) u0) (<= (len location) u100)))

;; Helper function to sanitize and validate certification
(define-private (validate-certification (certification (string-ascii 50)))
  (<= (len certification) u50))

;; --- Public Functions ---

;; @desc Registers a participant in the system (e.g., farmer, distributor).
;; @param principal-to-register The principal to be registered.
;; @param role The role of the participant (e.g., "farmer").
;; @param name The name of the farm or company.
;; @param location The physical location.
;; @param certification Any relevant certifications (e.g., "Organic").
;; @returns (response bool)
(define-public (register-participant 
  (principal-to-register principal) 
  (role (string-ascii 12)) 
  (name (string-ascii 50)) 
  (location (string-ascii 100)) 
  (certification (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? farms principal-to-register)) ERR-ALREADY-REGISTERED)
    (asserts! (is-valid-role role) ERR-INVALID-PARTICIPANT-TYPE)

    ;; Validate input parameters
    (asserts! (validate-name name) ERR-INVALID-PARTICIPANT-TYPE)
    (asserts! (validate-location location) ERR-INVALID-PARTICIPANT-TYPE)
    (asserts! (validate-certification certification) ERR-INVALID-PARTICIPANT-TYPE)

    ;; Register the participant details with validated inputs
    (map-set farms principal-to-register {
      name: name,
      location: location,
      certification: certification
    })

    ;; Set the participant role
    (map-set participant-roles principal-to-register role)
    (ok true)
  )
)

;; @desc Mints a new NFT representing a batch of produce.
;; @desc Only a registered "farmer" can mint a new batch.
;; @param metadata-uri A URI pointing to metadata about the product batch.
;; @returns (response uint) The new token ID.
(define-public (mint-product-batch (metadata-uri (string-utf8 256)))
  (begin
    (asserts! (is-eq (get-participant-role tx-sender) (some "farmer")) ERR-NOT-AUTHORIZED)
    (asserts! (> (len metadata-uri) u0) ERR-EMPTY-METADATA-URI)

    (let ((token-id (+ (var-get last-token-id) u1)))
      (try! (nft-mint? agri-batch token-id tx-sender))
      (map-set custody-history token-id (list { custodian: tx-sender, timestamp: block-height }))
      (var-set last-token-id token-id)
      (print { type: "mint", token-id: token-id, owner: tx-sender, metadata-uri: metadata-uri })
      (ok token-id)
    )
  )
)

;; @desc Transfers a product batch NFT to a new custodian.
;; @desc The new custodian must be a registered participant.
;; @param token-id The ID of the NFT to transfer.
;; @param new-custodian The principal of the new owner.
;; @returns (response bool)
(define-public (transfer-custody (token-id uint) (new-custodian principal))
  (let ((current-owner (unwrap! (nft-get-owner? agri-batch token-id) ERR-PRODUCT-NOT-FOUND)))
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? farms new-custodian)) ERR-INVALID-PARTICIPANT-TYPE)
    (asserts! (is-some (get-participant-role new-custodian)) ERR-INVALID-PARTICIPANT-TYPE)

    (try! (nft-transfer? agri-batch token-id tx-sender new-custodian))
    (try! (add-custody-event token-id new-custodian))
    (print { type: "transfer", token-id: token-id, from: tx-sender, to: new-custodian })
    (ok true)
  )
)

;; --- Read-Only Functions ---

;; @desc Retrieves the details of a registered farm or participant.
;; @param participant The principal to query.
;; @returns (optional (tuple))
(define-read-only (get-participant-details (participant principal))
  (map-get? farms participant)
)

;; @desc Retrieves the role of a participant.
;; @param participant The principal to query.
;; @returns (optional (string-ascii 12))
(define-read-only (get-participant-role (participant principal))
  (map-get? participant-roles participant)
)

;; @desc Retrieves the complete custody history for a specific product batch.
;; @param token-id The ID of the product batch NFT.
;; @returns (list)
(define-read-only (get-custody-history (token-id uint))
  (get-history token-id)
)

;; @desc Retrieves the current owner of a product batch NFT.
;; @param token-id The ID of the NFT.
;; @returns (optional principal)
(define-read-only (get-owner (token-id uint))
  (nft-get-owner? agri-batch token-id)
)

;; @desc Retrieves the total number of product batches minted.
;; @returns uint
(define-read-only (get-total-supply)
  (var-get last-token-id)
)

;; @desc Checks if a principal is registered as a specific role
;; @param participant The principal to check
;; @param expected-role The role to verify
;; @returns bool
(define-read-only (is-participant-role (participant principal) (expected-role (string-ascii 12)))
  (is-eq (get-participant-role participant) (some expected-role))
)

;; @desc Gets the number of custody transfers for a token
;; @param token-id The ID of the NFT
;; @returns uint
(define-read-only (get-custody-count (token-id uint))
  (len (get-history token-id))
)