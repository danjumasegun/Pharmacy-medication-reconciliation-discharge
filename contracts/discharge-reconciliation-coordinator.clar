;; Discharge Reconciliation Coordinator
;; Care transition platform for medication reconciliation during hospital discharge

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-already-reconciled (err u105))
(define-constant err-not-reconciled (err u106))

;; Data Variables
(define-data-var patient-id-nonce uint u0)
(define-data-var medication-id-nonce uint u0)
(define-data-var discrepancy-id-nonce uint u0)
(define-data-var consultation-id-nonce uint u0)
(define-data-var counseling-id-nonce uint u0)

;; Data Maps

;; Patient Profiles
(define-map patients
    { patient-id: uint }
    {
        patient-name: (string-ascii 100),
        date-of-birth: (string-ascii 10),
        admission-date: (string-ascii 10),
        discharge-date: (string-ascii 10),
        pharmacist: principal,
        reconciliation-status: (string-ascii 20),
        created-at: uint
    }
)

;; Hospital Medications
(define-map hospital-medications
    { medication-id: uint }
    {
        patient-id: uint,
        medication-name: (string-ascii 100),
        dosage: (string-ascii 50),
        frequency: (string-ascii 50),
        route: (string-ascii 30),
        prescriber: (string-ascii 100),
        start-date: (string-ascii 10),
        discontinuation-date: (string-ascii 10),
        active: bool,
        recorded-by: principal,
        recorded-at: uint
    }
)

;; Home Medications
(define-map home-medications
    { medication-id: uint }
    {
        patient-id: uint,
        medication-name: (string-ascii 100),
        dosage: (string-ascii 50),
        frequency: (string-ascii 50),
        route: (string-ascii 30),
        prescriber: (string-ascii 100),
        last-taken-date: (string-ascii 10),
        active: bool,
        recorded-by: principal,
        recorded-at: uint
    }
)

;; Medication Discrepancies
(define-map discrepancies
    { discrepancy-id: uint }
    {
        patient-id: uint,
        discrepancy-type: (string-ascii 50),
        hospital-med-id: uint,
        home-med-id: uint,
        description: (string-ascii 500),
        severity: (string-ascii 20),
        resolution-status: (string-ascii 20),
        identified-by: principal,
        identified-at: uint,
        resolved-at: uint
    }
)

;; Provider Consultations
(define-map consultations
    { consultation-id: uint }
    {
        patient-id: uint,
        discrepancy-id: uint,
        provider-name: (string-ascii 100),
        provider-type: (string-ascii 50),
        contact-method: (string-ascii 30),
        consultation-notes: (string-ascii 500),
        outcome: (string-ascii 200),
        consulted-by: principal,
        consulted-at: uint
    }
)

;; Patient Counseling Sessions
(define-map counseling-sessions
    { counseling-id: uint }
    {
        patient-id: uint,
        counseling-date: (string-ascii 10),
        duration-minutes: uint,
        topics-covered: (string-ascii 500),
        patient-understanding: (string-ascii 20),
        written-materials-provided: bool,
        follow-up-needed: bool,
        counselor: principal,
        counseled-at: uint
    }
)

;; Patient Lookup by Principal
(define-map patient-lookup
    { pharmacist: principal, lookup-key: (string-ascii 100) }
    { patient-id: uint }
)

;; Private Functions

(define-private (is-authorized (patient-id uint) (caller principal))
    (match (map-get? patients { patient-id: patient-id })
        patient (or (is-eq caller (get pharmacist patient)) (is-eq caller contract-owner))
        false
    )
)

;; Public Functions

;; Register Patient
(define-public (register-patient 
    (patient-name (string-ascii 100))
    (date-of-birth (string-ascii 10))
    (admission-date (string-ascii 10))
    (discharge-date (string-ascii 10)))
    (let
        (
            (new-patient-id (+ (var-get patient-id-nonce) u1))
        )
        (asserts! (> (len patient-name) u0) err-invalid-input)
        (asserts! (> (len date-of-birth) u0) err-invalid-input)
        
        (map-set patients
            { patient-id: new-patient-id }
            {
                patient-name: patient-name,
                date-of-birth: date-of-birth,
                admission-date: admission-date,
                discharge-date: discharge-date,
                pharmacist: tx-sender,
                reconciliation-status: "in-progress",
                created-at: block-height
            }
        )
        
        (map-set patient-lookup
            { pharmacist: tx-sender, lookup-key: patient-name }
            { patient-id: new-patient-id }
        )
        
        (var-set patient-id-nonce new-patient-id)
        (ok new-patient-id)
    )
)

;; Add Hospital Medication
(define-public (add-hospital-medication
    (patient-id uint)
    (medication-name (string-ascii 100))
    (dosage (string-ascii 50))
    (frequency (string-ascii 50))
    (route (string-ascii 30))
    (prescriber (string-ascii 100))
    (start-date (string-ascii 10))
    (discontinuation-date (string-ascii 10))
    (active bool))
    (let
        (
            (new-med-id (+ (var-get medication-id-nonce) u1))
        )
        (asserts! (is-authorized patient-id tx-sender) err-unauthorized)
        (asserts! (> (len medication-name) u0) err-invalid-input)
        
        (map-set hospital-medications
            { medication-id: new-med-id }
            {
                patient-id: patient-id,
                medication-name: medication-name,
                dosage: dosage,
                frequency: frequency,
                route: route,
                prescriber: prescriber,
                start-date: start-date,
                discontinuation-date: discontinuation-date,
                active: active,
                recorded-by: tx-sender,
                recorded-at: block-height
            }
        )
        
        (var-set medication-id-nonce new-med-id)
        (ok new-med-id)
    )
)

;; Add Home Medication
(define-public (add-home-medication
    (patient-id uint)
    (medication-name (string-ascii 100))
    (dosage (string-ascii 50))
    (frequency (string-ascii 50))
    (route (string-ascii 30))
    (prescriber (string-ascii 100))
    (last-taken-date (string-ascii 10))
    (active bool))
    (let
        (
            (new-med-id (+ (var-get medication-id-nonce) u1))
        )
        (asserts! (is-authorized patient-id tx-sender) err-unauthorized)
        (asserts! (> (len medication-name) u0) err-invalid-input)
        
        (map-set home-medications
            { medication-id: new-med-id }
            {
                patient-id: patient-id,
                medication-name: medication-name,
                dosage: dosage,
                frequency: frequency,
                route: route,
                prescriber: prescriber,
                last-taken-date: last-taken-date,
                active: active,
                recorded-by: tx-sender,
                recorded-at: block-height
            }
        )
        
        (var-set medication-id-nonce new-med-id)
        (ok new-med-id)
    )
)

;; Identify Discrepancy
(define-public (identify-discrepancy
    (patient-id uint)
    (discrepancy-type (string-ascii 50))
    (hospital-med-id uint)
    (home-med-id uint)
    (description (string-ascii 500))
    (severity (string-ascii 20)))
    (let
        (
            (new-discrepancy-id (+ (var-get discrepancy-id-nonce) u1))
        )
        (asserts! (is-authorized patient-id tx-sender) err-unauthorized)
        (asserts! (> (len discrepancy-type) u0) err-invalid-input)
        
        (map-set discrepancies
            { discrepancy-id: new-discrepancy-id }
            {
                patient-id: patient-id,
                discrepancy-type: discrepancy-type,
                hospital-med-id: hospital-med-id,
                home-med-id: home-med-id,
                description: description,
                severity: severity,
                resolution-status: "pending",
                identified-by: tx-sender,
                identified-at: block-height,
                resolved-at: u0
            }
        )
        
        (var-set discrepancy-id-nonce new-discrepancy-id)
        (ok new-discrepancy-id)
    )
)

;; Record Provider Consultation
(define-public (record-provider-consultation
    (patient-id uint)
    (discrepancy-id uint)
    (provider-name (string-ascii 100))
    (provider-type (string-ascii 50))
    (contact-method (string-ascii 30))
    (consultation-notes (string-ascii 500))
    (outcome (string-ascii 200)))
    (let
        (
            (new-consultation-id (+ (var-get consultation-id-nonce) u1))
        )
        (asserts! (is-authorized patient-id tx-sender) err-unauthorized)
        (asserts! (> (len provider-name) u0) err-invalid-input)
        
        (map-set consultations
            { consultation-id: new-consultation-id }
            {
                patient-id: patient-id,
                discrepancy-id: discrepancy-id,
                provider-name: provider-name,
                provider-type: provider-type,
                contact-method: contact-method,
                consultation-notes: consultation-notes,
                outcome: outcome,
                consulted-by: tx-sender,
                consulted-at: block-height
            }
        )
        
        (var-set consultation-id-nonce new-consultation-id)
        (ok new-consultation-id)
    )
)

;; Document Patient Counseling
(define-public (document-patient-counseling
    (patient-id uint)
    (counseling-date (string-ascii 10))
    (duration-minutes uint)
    (topics-covered (string-ascii 500))
    (patient-understanding (string-ascii 20))
    (written-materials-provided bool)
    (follow-up-needed bool))
    (let
        (
            (new-counseling-id (+ (var-get counseling-id-nonce) u1))
        )
        (asserts! (is-authorized patient-id tx-sender) err-unauthorized)
        (asserts! (> duration-minutes u0) err-invalid-input)
        
        (map-set counseling-sessions
            { counseling-id: new-counseling-id }
            {
                patient-id: patient-id,
                counseling-date: counseling-date,
                duration-minutes: duration-minutes,
                topics-covered: topics-covered,
                patient-understanding: patient-understanding,
                written-materials-provided: written-materials-provided,
                follow-up-needed: follow-up-needed,
                counselor: tx-sender,
                counseled-at: block-height
            }
        )
        
        (var-set counseling-id-nonce new-counseling-id)
        (ok new-counseling-id)
    )
)

;; Resolve Discrepancy
(define-public (resolve-discrepancy (discrepancy-id uint))
    (let
        (
            (discrepancy (unwrap! (map-get? discrepancies { discrepancy-id: discrepancy-id }) err-not-found))
        )
        (asserts! (is-authorized (get patient-id discrepancy) tx-sender) err-unauthorized)
        
        (map-set discrepancies
            { discrepancy-id: discrepancy-id }
            (merge discrepancy { 
                resolution-status: "resolved",
                resolved-at: block-height
            })
        )
        (ok true)
    )
)

;; Complete Reconciliation
(define-public (complete-reconciliation (patient-id uint))
    (let
        (
            (patient (unwrap! (map-get? patients { patient-id: patient-id }) err-not-found))
        )
        (asserts! (is-authorized patient-id tx-sender) err-unauthorized)
        (asserts! (is-eq (get reconciliation-status patient) "in-progress") err-already-reconciled)
        
        (map-set patients
            { patient-id: patient-id }
            (merge patient { reconciliation-status: "completed" })
        )
        (ok true)
    )
)

;; Read-only Functions

;; Get Patient
(define-read-only (get-patient (patient-id uint))
    (ok (map-get? patients { patient-id: patient-id }))
)

;; Get Hospital Medication
(define-read-only (get-hospital-medication (medication-id uint))
    (ok (map-get? hospital-medications { medication-id: medication-id }))
)

;; Get Home Medication
(define-read-only (get-home-medication (medication-id uint))
    (ok (map-get? home-medications { medication-id: medication-id }))
)

;; Get Discrepancy
(define-read-only (get-discrepancy (discrepancy-id uint))
    (ok (map-get? discrepancies { discrepancy-id: discrepancy-id }))
)

;; Get Consultation
(define-read-only (get-consultation (consultation-id uint))
    (ok (map-get? consultations { consultation-id: consultation-id }))
)

;; Get Counseling Session
(define-read-only (get-counseling-session (counseling-id uint))
    (ok (map-get? counseling-sessions { counseling-id: counseling-id }))
)

;; Get Patient ID by Lookup
(define-read-only (get-patient-by-lookup (pharmacist principal) (lookup-key (string-ascii 100)))
    (ok (map-get? patient-lookup { pharmacist: pharmacist, lookup-key: lookup-key }))
)

;; Get Current Nonces
(define-read-only (get-nonces)
    (ok {
        patient-id-nonce: (var-get patient-id-nonce),
        medication-id-nonce: (var-get medication-id-nonce),
        discrepancy-id-nonce: (var-get discrepancy-id-nonce),
        consultation-id-nonce: (var-get consultation-id-nonce),
        counseling-id-nonce: (var-get counseling-id-nonce)
    })
)

