;; Immunization Chain Tracker - Blockchain-Based Vaccine Management System Contract
;; 
;; This smart contract provides a decentralized platform for managing the complete
;; vaccine supply chain from manufacturing through patient administration. It ensures
;; transparent tracking of vaccine batches, maintains cold chain integrity through
;; temperature monitoring, records patient immunization histories, and validates
;; healthcare provider credentials. The system prevents counterfeit vaccines,
;; enforces proper dosage intervals, and creates an immutable audit trail for
;; regulatory compliance and public health management.

;; Store the principal address of the contract administrator
(define-data-var contract-admin principal tx-sender)

;; Error code definitions for various failure conditions
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-BATCH-DATA (err u101))
(define-constant ERR-BATCH-ALREADY-EXISTS (err u102))
(define-constant ERR-BATCH-NOT-FOUND (err u103))
(define-constant ERR-INSUFFICIENT-DOSES (err u104))
(define-constant ERR-INVALID-PATIENT-DATA (err u105))
(define-constant ERR-PATIENT-ALREADY-DOSED (err u106))
(define-constant ERR-TEMPERATURE-VIOLATION (err u107))
(define-constant ERR-BATCH-EXPIRED (err u108))
(define-constant ERR-INVALID-FACILITY (err u109))
(define-constant ERR-MAX-DOSES-EXCEEDED (err u110))
(define-constant ERR-DOSE-INTERVAL-VIOLATION (err u111))
(define-constant ERR-ADMIN-ONLY (err u112))
(define-constant ERR-INVALID-INPUT-DATA (err u113))
(define-constant ERR-INVALID-EXPIRATION (err u114))
(define-constant ERR-INVALID-CAPACITY (err u115))
(define-constant ERR-INVALID-PRINCIPAL (err u116))
(define-constant ERR-SELF-TRANSFER (err u117))

;; Temperature thresholds for vaccine cold chain storage in Celsius
(define-constant minimum-storage-temperature (- 70))
(define-constant maximum-storage-temperature 8)

;; Minimum days required between consecutive vaccine doses
(define-constant required-dose-interval-days u21)

;; Maximum number of doses a single patient can receive
(define-constant maximum-doses-per-patient u4)

;; Minimum character length for text validation
(define-constant minimum-text-length u1)

;; Current blockchain height for timestamp comparisons
(define-constant current-blockchain-height block-height)

;; Registry storing all vaccine batch information with detailed tracking data
(define-map batch-inventory
    { batch-id: (string-ascii 32) }
    {
        manufacturer: (string-ascii 50),
        product-name: (string-ascii 50),
        manufactured-at: uint,
        expires-at: uint,
        doses-available: uint,
        storage-temperature: int,
        status: (string-ascii 20),
        temperature-breaches: uint,
        facility-name: (string-ascii 100),
        notes: (string-ascii 500)
    }
)

;; Database of patient vaccination records with complete immunization history
(define-map patient-records
    { patient-identifier: (string-ascii 32) }
    {
        immunization-history: (list 10 {
            batch-reference: (string-ascii 32),
            administered-at: uint,
            product-name: (string-ascii 50),
            dose-sequence: uint,
            provider: principal,
            location: (string-ascii 100),
            next-scheduled-dose: (optional uint)
        }),
        total-doses: uint,
        reported-side-effects: (list 5 (string-ascii 200)),
        exemption-reason: (optional (string-ascii 200))
    }
)

;; Registry of authorized healthcare providers with credentials and affiliations
(define-map provider-credentials
    principal
    {
        role: (string-ascii 20),
        facility: (string-ascii 100),
        license-valid-until: uint
    }
)

;; Database of storage facilities with capacity and temperature monitoring
(define-map facility-inventory
    (string-ascii 100)
    {
        address: (string-ascii 200),
        capacity: uint,
        current-inventory: uint,
        temperature-readings: (list 100 {
            recorded-at: uint,
            temperature: int
        })
    }
)

;; Verify if the transaction sender is the contract administrator
(define-private (is-admin)
    (is-eq tx-sender (var-get contract-admin))
)

;; Validate that a short text field meets minimum length requirements
(define-private (valid-short-text (text (string-ascii 32)))
    (> (len text) minimum-text-length)
)

;; Validate that a medium text field meets minimum length requirements
(define-private (valid-medium-text (text (string-ascii 50)))
    (> (len text) minimum-text-length)
)

;; Validate that a standard text field meets minimum length requirements
(define-private (valid-standard-text (text (string-ascii 100)))
    (> (len text) minimum-text-length)
)

;; Validate that a long text field meets minimum length requirements
(define-private (valid-long-text (text (string-ascii 200)))
    (> (len text) minimum-text-length)
)

;; Validate that a role text field meets minimum length requirements
(define-private (valid-role-text (text (string-ascii 20)))
    (> (len text) minimum-text-length)
)

;; Verify that a timestamp is in the future relative to current block height
(define-private (is-future-timestamp (timestamp uint))
    (> timestamp current-blockchain-height)
)

;; Verify that a quantity value is greater than zero
(define-private (is-positive-quantity (quantity uint))
    (> quantity u0)
)

;; Validate that a principal address is not the zero address
(define-private (is-valid-principal (principal-address principal))
    (not (is-eq principal-address 'SP000000000000000000002Q6VF78))
)

;; Retrieve the current contract administrator's principal address
(define-read-only (get-admin)
    (ok (var-get contract-admin))
)

;; Check if a provider is authorized with a valid license
(define-read-only (is-provider-authorized (provider principal))
    (match (map-get? provider-credentials provider)
        credentials (>= (get license-valid-until credentials) current-blockchain-height)
        false
    )
)

;; Retrieve complete information about a specific vaccine batch
(define-read-only (get-batch-info (batch-id (string-ascii 32)))
    (map-get? batch-inventory {batch-id: batch-id})
)

;; Retrieve complete immunization record for a specific patient
(define-read-only (get-patient-history (patient-id (string-ascii 32)))
    (map-get? patient-records {patient-identifier: patient-id})
)

;; Retrieve information about a specific storage facility
(define-read-only (get-facility-info (facility-name (string-ascii 100)))
    (map-get? facility-inventory facility-name)
)

;; Verify if a vaccine batch is valid and usable for administration
(define-read-only (is-batch-usable (batch-id (string-ascii 32)))
    (match (map-get? batch-inventory {batch-id: batch-id})
        batch-info (and
            (is-eq (get status batch-info) "active")
            (> (get doses-available batch-info) u0)
            (<= current-blockchain-height (get expires-at batch-info))
            (<= (get temperature-breaches batch-info) u2))
        false
    )
)

;; Transfer contract administration to a new principal address
(define-public (change-admin (new-admin principal))
    (begin
        ;; Only current admin can transfer administration rights
        (asserts! (is-admin) ERR-ADMIN-ONLY)
        ;; Ensure the new admin address is valid
        (asserts! (is-valid-principal new-admin) ERR-INVALID-PRINCIPAL)
        ;; Prevent transferring to self
        (asserts! (not (is-eq tx-sender new-admin)) ERR-SELF-TRANSFER)
        (ok (var-set contract-admin new-admin))
    )
)

;; Register a new healthcare provider with credentials and facility affiliation
(define-public (add-provider
    (provider-address principal)
    (provider-role (string-ascii 20))
    (affiliated-facility (string-ascii 100))
    (license-expiration uint))
    (begin
        ;; Only admin can register new providers
        (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
        ;; Validate provider principal address
        (asserts! (is-valid-principal provider-address) ERR-INVALID-PRINCIPAL)
        ;; Validate role description
        (asserts! (valid-role-text provider-role) ERR-INVALID-INPUT-DATA)
        ;; Validate facility name
        (asserts! (valid-standard-text affiliated-facility) ERR-INVALID-INPUT-DATA)
        ;; Ensure license expiration is in the future
        (asserts! (is-future-timestamp license-expiration) ERR-INVALID-EXPIRATION)
        (ok (map-set provider-credentials
            provider-address
            {
                role: provider-role,
                facility: affiliated-facility,
                license-valid-until: license-expiration
            }))
    )
)

;; Register a new storage facility with capacity and location details
(define-public (add-facility
    (facility-name (string-ascii 100))
    (physical-address (string-ascii 200))
    (storage-capacity uint))
    (begin
        ;; Only admin can register new facilities
        (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
        ;; Validate facility name
        (asserts! (valid-standard-text facility-name) ERR-INVALID-INPUT-DATA)
        ;; Validate physical address
        (asserts! (valid-long-text physical-address) ERR-INVALID-INPUT-DATA)
        ;; Ensure capacity is positive
        (asserts! (is-positive-quantity storage-capacity) ERR-INVALID-CAPACITY)
        (ok (map-set facility-inventory
            facility-name
            {
                address: physical-address,
                capacity: storage-capacity,
                current-inventory: u0,
                temperature-readings: (list)
            }))
    )
)

;; Register a new vaccine batch with complete manufacturing and storage details
(define-public (create-batch
    (batch-identifier (string-ascii 32))
    (manufacturer-name (string-ascii 50))
    (vaccine-product (string-ascii 50))
    (production-timestamp uint)
    (expiration-timestamp uint)
    (initial-doses uint)
    (temperature int)
    (storage-facility (string-ascii 100)))
    (begin
        ;; Only authorized providers can register batches
        (asserts! (is-provider-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        ;; Validate batch identifier
        (asserts! (valid-short-text batch-identifier) ERR-INVALID-INPUT-DATA)
        ;; Validate manufacturer name
        (asserts! (valid-medium-text manufacturer-name) ERR-INVALID-INPUT-DATA)
        ;; Validate product name
        (asserts! (valid-medium-text vaccine-product) ERR-INVALID-INPUT-DATA)
        ;; Validate facility name
        (asserts! (valid-standard-text storage-facility) ERR-INVALID-INPUT-DATA)
        ;; Ensure batch doesn't already exist
        (asserts! (is-none (map-get? batch-inventory {batch-id: batch-identifier})) ERR-BATCH-ALREADY-EXISTS)
        ;; Ensure dose count is positive
        (asserts! (is-positive-quantity initial-doses) ERR-INVALID-BATCH-DATA)
        ;; Ensure expiration is in the future
        (asserts! (is-future-timestamp expiration-timestamp) ERR-INVALID-EXPIRATION)
        ;; Ensure expiration is after production
        (asserts! (> expiration-timestamp production-timestamp) ERR-INVALID-BATCH-DATA)
        ;; Validate temperature is within acceptable range
        (asserts! (and (>= temperature minimum-storage-temperature)
                      (<= temperature maximum-storage-temperature))
                 ERR-TEMPERATURE-VIOLATION)
        
        (ok (map-set batch-inventory
            {batch-id: batch-identifier}
            {
                manufacturer: manufacturer-name,
                product-name: vaccine-product,
                manufactured-at: production-timestamp,
                expires-at: expiration-timestamp,
                doses-available: initial-doses,
                storage-temperature: temperature,
                status: "active",
                temperature-breaches: u0,
                facility-name: storage-facility,
                notes: ""
            }))
    )
)

;; Update the operational status of a vaccine batch
(define-public (modify-batch-status
    (batch-identifier (string-ascii 32))
    (updated-status (string-ascii 20)))
    (begin
        ;; Only authorized providers can update batch status
        (asserts! (is-provider-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        ;; Validate batch identifier
        (asserts! (valid-short-text batch-identifier) ERR-INVALID-INPUT-DATA)
        ;; Validate status text
        (asserts! (valid-role-text updated-status) ERR-INVALID-INPUT-DATA)
        (match (map-get? batch-inventory {batch-id: batch-identifier})
            batch-data (ok (map-set batch-inventory
                {batch-id: batch-identifier}
                (merge batch-data {status: updated-status})))
            ERR-BATCH-NOT-FOUND
        )
    )
)

;; Record a temperature breach event for cold chain monitoring
(define-public (record-temperature-breach
    (batch-identifier (string-ascii 32))
    (recorded-temperature int))
    (begin
        ;; Only authorized providers can log breaches
        (asserts! (is-provider-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        ;; Validate batch identifier
        (asserts! (valid-short-text batch-identifier) ERR-INVALID-INPUT-DATA)
        (match (map-get? batch-inventory {batch-id: batch-identifier})
            batch-data (ok (map-set batch-inventory
                {batch-id: batch-identifier}
                (merge batch-data {
                    temperature-breaches: (+ (get temperature-breaches batch-data) u1),
                    status: (if (> (get temperature-breaches batch-data) u2)
                                          "compromised"
                                          (get status batch-data))
                })))
            ERR-BATCH-NOT-FOUND
        )
    )
)

;; Administer a vaccine dose to a patient and record the immunization event
(define-public (record-vaccination
    (patient-identifier (string-ascii 32))
    (batch-identifier (string-ascii 32))
    (administration-location (string-ascii 100)))
    (begin
        ;; Only authorized providers can administer vaccines
        (asserts! (is-provider-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        ;; Validate patient identifier
        (asserts! (valid-short-text patient-identifier) ERR-INVALID-PATIENT-DATA)
        ;; Validate batch identifier
        (asserts! (valid-short-text batch-identifier) ERR-INVALID-INPUT-DATA)
        ;; Validate location
        (asserts! (valid-standard-text administration-location) ERR-INVALID-FACILITY)
        
        (match (map-get? batch-inventory {batch-id: batch-identifier})
            batch-data (begin
                ;; Ensure batch has available doses
                (asserts! (> (get doses-available batch-data) u0) ERR-INSUFFICIENT-DOSES)
                ;; Ensure batch is active
                (asserts! (is-eq (get status batch-data) "active") ERR-INVALID-BATCH-DATA)
                ;; Ensure batch hasn't expired
                (asserts! (<= current-blockchain-height (get expires-at batch-data)) ERR-BATCH-EXPIRED)
                
                ;; Decrement batch inventory
                (map-set batch-inventory
                    {batch-id: batch-identifier}
                    (merge batch-data {doses-available: (- (get doses-available batch-data) u1)}))
                
                ;; Record vaccination in patient record
                (match (map-get? patient-records {patient-identifier: patient-identifier})
                    existing-record (begin
                        ;; Ensure patient hasn't exceeded maximum doses
                        (asserts! (< (get total-doses existing-record) maximum-doses-per-patient)
                                ERR-MAX-DOSES-EXCEEDED)
                        
                        (let ((next-dose-number (+ (get total-doses existing-record) u1)))
                            ;; Validate minimum interval between doses for subsequent vaccinations
                            (if (> next-dose-number u1)
                                (asserts! (>= (- current-blockchain-height
                                    (get administered-at (unwrap-panic (element-at
                                        (get immunization-history existing-record)
                                        (- next-dose-number u2)))))
                                    required-dose-interval-days)
                                    ERR-DOSE-INTERVAL-VIOLATION)
                                true
                            )
                            
                            ;; Add vaccination event to patient history
                            (ok (map-set patient-records
                                {patient-identifier: patient-identifier}
                                {
                                    immunization-history: (unwrap-panic (as-max-len?
                                        (append (get immunization-history existing-record)
                                            {
                                                batch-reference: batch-identifier,
                                                administered-at: current-blockchain-height,
                                                product-name: (get product-name batch-data),
                                                dose-sequence: next-dose-number,
                                                provider: tx-sender,
                                                location: administration-location,
                                                next-scheduled-dose: (some (+ current-blockchain-height required-dose-interval-days))
                                            }
                                        ) u10)),
                                    total-doses: next-dose-number,
                                    reported-side-effects: (get reported-side-effects existing-record),
                                    exemption-reason: (get exemption-reason existing-record)
                                }))))
                    ;; Create initial patient record for first vaccination
                    (ok (map-set patient-records
                        {patient-identifier: patient-identifier}
                        {
                            immunization-history: (list
                                {
                                    batch-reference: batch-identifier,
                                    administered-at: current-blockchain-height,
                                    product-name: (get product-name batch-data),
                                    dose-sequence: u1,
                                    provider: tx-sender,
                                    location: administration-location,
                                    next-scheduled-dose: (some (+ current-blockchain-height required-dose-interval-days))
                                }),
                            total-doses: u1,
                            reported-side-effects: (list),
                            exemption-reason: none
                        })))
            )
            ERR-BATCH-NOT-FOUND
        )
    )
)