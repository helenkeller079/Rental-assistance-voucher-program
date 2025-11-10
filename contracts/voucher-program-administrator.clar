;; Voucher Program Administrator
;; Manages housing voucher issuance, tenant eligibility, unit inspections, rent payments, and landlord participation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-voucher-expired (err u105))
(define-constant err-unit-not-approved (err u106))
(define-constant err-insufficient-funds (err u107))

;; Data Variables
(define-data-var voucher-counter uint u0)
(define-data-var unit-counter uint u0)
(define-data-var inspection-counter uint u0)
(define-data-var payment-counter uint u0)
(define-data-var landlord-counter uint u0)

;; Vouchers
(define-map vouchers
    { voucher-id: uint }
    {
        tenant-id: principal,
        tenant-name: (string-ascii 200),
        household-size: uint,
        annual-income: uint,
        voucher-amount: uint,
        issue-date: uint,
        expiration-date: uint,
        status: (string-ascii 30),
        is-active: bool,
        voucher-type: (string-ascii 50),
        recertification-date: uint
    }
)

;; Tenant Voucher Lookup
(define-map tenant-vouchers
    { tenant-id: principal }
    { voucher-id: uint }
)

;; Rental Units
(define-map rental-units
    { unit-id: uint }
    {
        landlord-id: principal,
        property-address: (string-ascii 300),
        unit-number: (string-ascii 50),
        bedroom-count: uint,
        monthly-rent: uint,
        is-approved: bool,
        approval-date: uint,
        last-inspection-date: uint,
        status: (string-ascii 30),
        occupied: bool,
        current-tenant: (optional principal)
    }
)

;; Landlords
(define-map landlords
    { landlord-id: principal }
    {
        landlord-name: (string-ascii 200),
        contact-info: (string-ascii 300),
        total-units: uint,
        approved-units: uint,
        payment-account: (string-ascii 200),
        is-active: bool,
        enrollment-date: uint,
        total-payments-received: uint
    }
)

;; Unit Inspections
(define-map inspections
    { inspection-id: uint }
    {
        unit-id: uint,
        inspector-id: principal,
        inspection-date: uint,
        inspection-type: (string-ascii 50),
        passed: bool,
        findings: (string-ascii 500),
        violations-found: uint,
        follow-up-required: bool,
        follow-up-date: (optional uint)
    }
)

;; Rent Payments
(define-map rent-payments
    { payment-id: uint }
    {
        voucher-id: uint,
        unit-id: uint,
        landlord-id: principal,
        tenant-id: principal,
        payment-month: uint,
        payment-year: uint,
        tenant-portion: uint,
        program-portion: uint,
        total-amount: uint,
        payment-date: uint,
        status: (string-ascii 30)
    }
)

;; Lease Agreements
(define-map lease-agreements
    { voucher-id: uint, unit-id: uint }
    {
        landlord-id: principal,
        tenant-id: principal,
        lease-start-date: uint,
        lease-end-date: uint,
        monthly-rent: uint,
        tenant-portion: uint,
        program-portion: uint,
        is-active: bool,
        signed-date: uint
    }
)

;; Tenant Eligibility
(define-map tenant-eligibility
    { tenant-id: principal, period: uint }
    {
        verified: bool,
        verification-date: uint,
        annual-income: uint,
        household-size: uint,
        income-category: (string-ascii 50),
        next-recertification: uint,
        verified-by: principal
    }
)

;; Inspectors
(define-map inspectors
    { inspector-id: principal }
    {
        inspector-name: (string-ascii 200),
        certification-number: (string-ascii 50),
        is-active: bool,
        total-inspections: uint
    }
)

;; Authorization
(define-map authorized-users
    { user: principal }
    { 
        authorized: bool,
        role: (string-ascii 30)
    }
)

;; Read-only functions

(define-read-only (get-voucher (voucher-id uint))
    (map-get? vouchers { voucher-id: voucher-id })
)

(define-read-only (get-tenant-voucher (tenant-id principal))
    (match (map-get? tenant-vouchers { tenant-id: tenant-id })
        voucher-data (get-voucher (get voucher-id voucher-data))
        none
    )
)

(define-read-only (get-unit (unit-id uint))
    (map-get? rental-units { unit-id: unit-id })
)

(define-read-only (get-landlord (landlord-id principal))
    (map-get? landlords { landlord-id: landlord-id })
)

(define-read-only (get-inspection (inspection-id uint))
    (map-get? inspections { inspection-id: inspection-id })
)

(define-read-only (get-payment (payment-id uint))
    (map-get? rent-payments { payment-id: payment-id })
)

(define-read-only (get-lease (voucher-id uint) (unit-id uint))
    (map-get? lease-agreements { voucher-id: voucher-id, unit-id: unit-id })
)

(define-read-only (is-authorized (user principal))
    (default-to false (get authorized (map-get? authorized-users { user: user })))
)

(define-read-only (is-voucher-valid (voucher-id uint))
    (match (get-voucher voucher-id)
        voucher
            (and 
                (get is-active voucher)
                (> (get expiration-date voucher) block-height)
            )
        false
    )
)

(define-read-only (calculate-tenant-portion (annual-income uint) (monthly-rent uint))
    (let
        (
            (monthly-income (/ annual-income u12))
            (thirty-percent (* monthly-income u30))
            (calculated-portion (/ thirty-percent u100))
        )
        (if (> calculated-portion monthly-rent)
            monthly-rent
            calculated-portion
        )
    )
)

;; Public functions

;; Issue voucher
(define-public (issue-voucher
    (tenant-id principal)
    (tenant-name (string-ascii 200))
    (household-size uint)
    (annual-income uint)
    (voucher-amount uint)
    (expiration-date uint)
    (voucher-type (string-ascii 50)))
    (let
        (
            (new-voucher-id (+ (var-get voucher-counter) u1))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (is-none (map-get? tenant-vouchers { tenant-id: tenant-id })) err-already-exists)
        
        (map-set vouchers
            { voucher-id: new-voucher-id }
            {
                tenant-id: tenant-id,
                tenant-name: tenant-name,
                household-size: household-size,
                annual-income: annual-income,
                voucher-amount: voucher-amount,
                issue-date: block-height,
                expiration-date: expiration-date,
                status: "active",
                is-active: true,
                voucher-type: voucher-type,
                recertification-date: (+ block-height u52560)
            }
        )
        
        (map-set tenant-vouchers
            { tenant-id: tenant-id }
            { voucher-id: new-voucher-id }
        )
        
        (var-set voucher-counter new-voucher-id)
        (ok new-voucher-id)
    )
)

;; Register landlord
(define-public (register-landlord
    (landlord-id principal)
    (landlord-name (string-ascii 200))
    (contact-info (string-ascii 300))
    (payment-account (string-ascii 200)))
    (begin
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (is-none (get-landlord landlord-id)) err-already-exists)
        
        (ok (map-set landlords
            { landlord-id: landlord-id }
            {
                landlord-name: landlord-name,
                contact-info: contact-info,
                total-units: u0,
                approved-units: u0,
                payment-account: payment-account,
                is-active: true,
                enrollment-date: block-height,
                total-payments-received: u0
            }
        ))
    )
)

;; Add rental unit
(define-public (add-rental-unit
    (landlord-id principal)
    (property-address (string-ascii 300))
    (unit-number (string-ascii 50))
    (bedroom-count uint)
    (monthly-rent uint))
    (let
        (
            (new-unit-id (+ (var-get unit-counter) u1))
            (landlord-data (unwrap! (get-landlord landlord-id) err-not-found))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        
        (map-set rental-units
            { unit-id: new-unit-id }
            {
                landlord-id: landlord-id,
                property-address: property-address,
                unit-number: unit-number,
                bedroom-count: bedroom-count,
                monthly-rent: monthly-rent,
                is-approved: false,
                approval-date: u0,
                last-inspection-date: u0,
                status: "pending",
                occupied: false,
                current-tenant: none
            }
        )
        
        (map-set landlords
            { landlord-id: landlord-id }
            (merge landlord-data {
                total-units: (+ (get total-units landlord-data) u1)
            })
        )
        
        (var-set unit-counter new-unit-id)
        (ok new-unit-id)
    )
)

;; Schedule inspection
(define-public (schedule-inspection
    (unit-id uint)
    (inspector-id principal)
    (inspection-date uint)
    (inspection-type (string-ascii 50)))
    (let
        (
            (new-inspection-id (+ (var-get inspection-counter) u1))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (is-some (get-unit unit-id)) err-not-found)
        
        (map-set inspections
            { inspection-id: new-inspection-id }
            {
                unit-id: unit-id,
                inspector-id: inspector-id,
                inspection-date: inspection-date,
                inspection-type: inspection-type,
                passed: false,
                findings: "",
                violations-found: u0,
                follow-up-required: false,
                follow-up-date: none
            }
        )
        
        (var-set inspection-counter new-inspection-id)
        (ok new-inspection-id)
    )
)

;; Complete inspection
(define-public (complete-inspection
    (inspection-id uint)
    (passed bool)
    (findings (string-ascii 500))
    (violations-found uint))
    (let
        (
            (inspection-data (unwrap! (get-inspection inspection-id) err-not-found))
            (unit-data (unwrap! (get-unit (get unit-id inspection-data)) err-not-found))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        
        (map-set inspections
            { inspection-id: inspection-id }
            (merge inspection-data {
                passed: passed,
                findings: findings,
                violations-found: violations-found,
                follow-up-required: (and (not passed) (> violations-found u0))
            })
        )
        
        (if passed
            (let
                (
                    (landlord-data (unwrap! (get-landlord (get landlord-id unit-data)) err-not-found))
                )
                (map-set rental-units
                    { unit-id: (get unit-id inspection-data) }
                    (merge unit-data {
                        is-approved: true,
                        approval-date: block-height,
                        last-inspection-date: block-height,
                        status: "approved"
                    })
                )
                (map-set landlords
                    { landlord-id: (get landlord-id unit-data) }
                    (merge landlord-data {
                        approved-units: (+ (get approved-units landlord-data) u1)
                    })
                )
                true
            )
            true
        )
        
        (ok true)
    )
)

;; Create lease
(define-public (create-lease
    (voucher-id uint)
    (unit-id uint)
    (lease-start-date uint)
    (lease-end-date uint))
    (let
        (
            (voucher-data (unwrap! (get-voucher voucher-id) err-not-found))
            (unit-data (unwrap! (get-unit unit-id) err-not-found))
            (tenant-portion (calculate-tenant-portion 
                (get annual-income voucher-data) 
                (get monthly-rent unit-data)))
            (program-portion (- (get monthly-rent unit-data) tenant-portion))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (get is-approved unit-data) err-unit-not-approved)
        (asserts! (not (get occupied unit-data)) err-already-exists)
        (asserts! (is-voucher-valid voucher-id) err-voucher-expired)
        
        (map-set lease-agreements
            { voucher-id: voucher-id, unit-id: unit-id }
            {
                landlord-id: (get landlord-id unit-data),
                tenant-id: (get tenant-id voucher-data),
                lease-start-date: lease-start-date,
                lease-end-date: lease-end-date,
                monthly-rent: (get monthly-rent unit-data),
                tenant-portion: tenant-portion,
                program-portion: program-portion,
                is-active: true,
                signed-date: block-height
            }
        )
        
        (map-set rental-units
            { unit-id: unit-id }
            (merge unit-data {
                occupied: true,
                current-tenant: (some (get tenant-id voucher-data)),
                status: "occupied"
            })
        )
        
        (ok true)
    )
)

;; Process rent payment
(define-public (process-rent-payment
    (voucher-id uint)
    (unit-id uint)
    (payment-month uint)
    (payment-year uint))
    (let
        (
            (new-payment-id (+ (var-get payment-counter) u1))
            (lease-data (unwrap! (get-lease voucher-id unit-id) err-not-found))
            (voucher-data (unwrap! (get-voucher voucher-id) err-not-found))
            (unit-data (unwrap! (get-unit unit-id) err-not-found))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (get is-active lease-data) err-invalid-input)
        
        (map-set rent-payments
            { payment-id: new-payment-id }
            {
                voucher-id: voucher-id,
                unit-id: unit-id,
                landlord-id: (get landlord-id lease-data),
                tenant-id: (get tenant-id lease-data),
                payment-month: payment-month,
                payment-year: payment-year,
                tenant-portion: (get tenant-portion lease-data),
                program-portion: (get program-portion lease-data),
                total-amount: (get monthly-rent lease-data),
                payment-date: block-height,
                status: "processed"
            }
        )
        
        (let
            (
                (landlord-data (unwrap! (get-landlord (get landlord-id lease-data)) err-not-found))
            )
            (map-set landlords
                { landlord-id: (get landlord-id lease-data) }
                (merge landlord-data {
                    total-payments-received: (+ (get total-payments-received landlord-data) (get monthly-rent lease-data))
                })
            )
        )
        
        (var-set payment-counter new-payment-id)
        (ok new-payment-id)
    )
)

;; Terminate lease
(define-public (terminate-lease
    (voucher-id uint)
    (unit-id uint))
    (let
        (
            (lease-data (unwrap! (get-lease voucher-id unit-id) err-not-found))
            (unit-data (unwrap! (get-unit unit-id) err-not-found))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (get is-active lease-data) err-invalid-input)
        
        (map-set lease-agreements
            { voucher-id: voucher-id, unit-id: unit-id }
            (merge lease-data { is-active: false })
        )
        
        (ok (map-set rental-units
            { unit-id: unit-id }
            (merge unit-data {
                occupied: false,
                current-tenant: none,
                status: "approved"
            })
        ))
    )
)

;; Recertify tenant
(define-public (recertify-tenant
    (voucher-id uint)
    (new-annual-income uint)
    (new-household-size uint)
    (next-recertification uint))
    (let
        (
            (voucher-data (unwrap! (get-voucher voucher-id) err-not-found))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        
        (ok (map-set vouchers
            { voucher-id: voucher-id }
            (merge voucher-data {
                annual-income: new-annual-income,
                household-size: new-household-size,
                recertification-date: next-recertification
            })
        ))
    )
)

;; Authorize user
(define-public (authorize-user (user principal) (role (string-ascii 30)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-users 
            { user: user } 
            { authorized: true, role: role }
        ))
    )
)

;; Revoke user authorization
(define-public (revoke-user (user principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-users 
            { user: user } 
            { authorized: false, role: "" }
        ))
    )
)
