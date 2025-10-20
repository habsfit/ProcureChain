;; title: ProcureChain
;; version: 1.0.0
;; summary: A procurement invoicing system with budget tracking, approval workflows, and spend analytics
;; description: This contract manages procurement invoices, budgets, approvals, and provides spend analytics

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVOICE-NOT-FOUND (err u101))
(define-constant ERR-INVOICE-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-BUDGET (err u104))
(define-constant ERR-ALREADY-APPROVED (err u105))
(define-constant ERR-ALREADY-REJECTED (err u106))
(define-constant ERR-BUDGET-NOT-FOUND (err u107))
(define-constant ERR-INVALID-STATUS (err u108))
(define-constant ERR-DEPARTMENT-NOT-FOUND (err u109))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Invoice status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-APPROVED u1)
(define-constant STATUS-REJECTED u2)
(define-constant STATUS-PAID u3)

;; data vars
;;

;; Counter for invoice IDs
(define-data-var invoice-id-nonce uint u0)

;; Counter for department IDs
(define-data-var department-id-nonce uint u0)

;; data maps
;;

;; Department budgets
(define-map departments
    { department-id: uint }
    {
        name: (string-ascii 50),
        total-budget: uint,
        spent-amount: uint,
        manager: principal,
        active: bool
    }
)

;; Invoices
(define-map invoices
    { invoice-id: uint }
    {
        vendor: (string-ascii 100),
        department-id: uint,
        amount: uint,
        description: (string-ascii 200),
        status: uint,
        created-by: principal,
        created-at: uint,
        approved-by: (optional principal),
        approved-at: (optional uint),
        paid-at: (optional uint)
    }
)

;; Approved managers - mapping of principals who can approve invoices
(define-map approved-managers
    { manager: principal }
    { approved: bool }
)

;; Vendor spend tracking
(define-map vendor-spend
    { vendor: (string-ascii 100) }
    { total-spent: uint, invoice-count: uint }
)

;; Department-vendor spend tracking
(define-map department-vendor-spend
    { department-id: uint, vendor: (string-ascii 100) }
    { total-spent: uint }
)

;; public functions
;;

;; Initialize a new department
(define-public (create-department (name (string-ascii 50)) (total-budget uint) (manager principal))
    (let
        (
            (new-department-id (+ (var-get department-id-nonce) u1))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> total-budget u0) ERR-INVALID-AMOUNT)

        (map-set departments
            { department-id: new-department-id }
            {
                name: name,
                total-budget: total-budget,
                spent-amount: u0,
                manager: manager,
                active: true
            }
        )

        ;; Add manager to approved managers
        (map-set approved-managers { manager: manager } { approved: true })

        (var-set department-id-nonce new-department-id)
        (ok new-department-id)
    )
)

;; Update department budget
(define-public (update-department-budget (department-id uint) (new-budget uint))
    (let
        (
            (department (unwrap! (map-get? departments { department-id: department-id }) ERR-DEPARTMENT-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> new-budget u0) ERR-INVALID-AMOUNT)

        (map-set departments
            { department-id: department-id }
            (merge department { total-budget: new-budget })
        )
        (ok true)
    )
)

;; Create a new invoice
(define-public (create-invoice
    (vendor (string-ascii 100))
    (department-id uint)
    (amount uint)
    (description (string-ascii 200)))
    (let
        (
            (new-invoice-id (+ (var-get invoice-id-nonce) u1))
            (department (unwrap! (map-get? departments { department-id: department-id }) ERR-DEPARTMENT-NOT-FOUND))
            (available-budget (- (get total-budget department) (get spent-amount department)))
        )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (get active department) ERR-DEPARTMENT-NOT-FOUND)
        (asserts! (>= available-budget amount) ERR-INSUFFICIENT-BUDGET)

        (map-set invoices
            { invoice-id: new-invoice-id }
            {
                vendor: vendor,
                department-id: department-id,
                amount: amount,
                description: description,
                status: STATUS-PENDING,
                created-by: tx-sender,
                created-at: stacks-block-height,
                approved-by: none,
                approved-at: none,
                paid-at: none
            }
        )

        (var-set invoice-id-nonce new-invoice-id)
        (ok new-invoice-id)
    )
)

;; Approve an invoice
(define-public (approve-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
            (department (unwrap! (map-get? departments { department-id: (get department-id invoice) }) ERR-DEPARTMENT-NOT-FOUND))
            (manager-status (unwrap! (map-get? approved-managers { manager: tx-sender }) ERR-NOT-AUTHORIZED))
        )
        (asserts! (get approved manager-status) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status invoice) STATUS-PENDING) ERR-INVALID-STATUS)

        ;; Update invoice status
        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice {
                status: STATUS-APPROVED,
                approved-by: (some tx-sender),
                approved-at: (some stacks-block-height)
            })
        )

        (ok true)
    )
)

;; Reject an invoice
(define-public (reject-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
            (manager-status (unwrap! (map-get? approved-managers { manager: tx-sender }) ERR-NOT-AUTHORIZED))
        )
        (asserts! (get approved manager-status) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status invoice) STATUS-PENDING) ERR-INVALID-STATUS)

        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice { status: STATUS-REJECTED })
        )

        (ok true)
    )
)

;; Mark invoice as paid and update spending
(define-public (mark-invoice-paid (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
            (department (unwrap! (map-get? departments { department-id: (get department-id invoice) }) ERR-DEPARTMENT-NOT-FOUND))
            (vendor-data (default-to { total-spent: u0, invoice-count: u0 }
                (map-get? vendor-spend { vendor: (get vendor invoice) })))
            (dept-vendor-data (default-to { total-spent: u0 }
                (map-get? department-vendor-spend { department-id: (get department-id invoice), vendor: (get vendor invoice) })))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status invoice) STATUS-APPROVED) ERR-INVALID-STATUS)

        ;; Update invoice status
        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice {
                status: STATUS-PAID,
                paid-at: (some stacks-block-height)
            })
        )

        ;; Update department spent amount
        (map-set departments
            { department-id: (get department-id invoice) }
            (merge department {
                spent-amount: (+ (get spent-amount department) (get amount invoice))
            })
        )

        ;; Update vendor spend tracking
        (map-set vendor-spend
            { vendor: (get vendor invoice) }
            {
                total-spent: (+ (get total-spent vendor-data) (get amount invoice)),
                invoice-count: (+ (get invoice-count vendor-data) u1)
            }
        )

        ;; Update department-vendor spend tracking
        (map-set department-vendor-spend
            { department-id: (get department-id invoice), vendor: (get vendor invoice) }
            { total-spent: (+ (get total-spent dept-vendor-data) (get amount invoice)) }
        )

        (ok true)
    )
)

;; Add or remove approved managers
(define-public (set-manager-approval (manager principal) (approved bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set approved-managers { manager: manager } { approved: approved })
        (ok true)
    )
)

;; Deactivate a department
(define-public (deactivate-department (department-id uint))
    (let
        (
            (department (unwrap! (map-get? departments { department-id: department-id }) ERR-DEPARTMENT-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        (map-set departments
            { department-id: department-id }
            (merge department { active: false })
        )
        (ok true)
    )
)

;; read only functions
;;

;; Get invoice details
(define-read-only (get-invoice (invoice-id uint))
    (ok (map-get? invoices { invoice-id: invoice-id }))
)

;; Get department details
(define-read-only (get-department (department-id uint))
    (ok (map-get? departments { department-id: department-id }))
)

;; Get department budget status
(define-read-only (get-department-budget-status (department-id uint))
    (match (map-get? departments { department-id: department-id })
        department (ok {
            total-budget: (get total-budget department),
            spent-amount: (get spent-amount department),
            available-budget: (- (get total-budget department) (get spent-amount department)),
            utilization-rate: (/ (* (get spent-amount department) u100) (get total-budget department))
        })
        ERR-DEPARTMENT-NOT-FOUND
    )
)

;; Get vendor spend analytics
(define-read-only (get-vendor-spend (vendor (string-ascii 100)))
    (ok (map-get? vendor-spend { vendor: vendor }))
)

;; Get department-vendor spend
(define-read-only (get-department-vendor-spend (department-id uint) (vendor (string-ascii 100)))
    (ok (map-get? department-vendor-spend { department-id: department-id, vendor: vendor }))
)

;; Check if manager is approved
(define-read-only (is-approved-manager (manager principal))
    (match (map-get? approved-managers { manager: manager })
        status (ok (get approved status))
        (ok false)
    )
)

;; Get current invoice ID nonce
(define-read-only (get-invoice-nonce)
    (ok (var-get invoice-id-nonce))
)

;; Get current department ID nonce
(define-read-only (get-department-nonce)
    (ok (var-get department-id-nonce))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok CONTRACT-OWNER)
)

;; private functions
;;
