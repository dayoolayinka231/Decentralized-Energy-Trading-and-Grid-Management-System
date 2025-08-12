;; Energy Efficiency Incentive Contract
;; Provides rebates for energy-saving appliances and home improvements

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-INVALID-AMOUNT (err u501))
(define-constant ERR-APPLICATION-NOT-FOUND (err u502))
(define-constant ERR-PROGRAM-NOT-FOUND (err u503))
(define-constant ERR-INSUFFICIENT-FUNDS (err u504))
(define-constant ERR-INVALID-PARAMETERS (err u505))
(define-constant ERR-APPLICATION-ALREADY-PROCESSED (err u506))

;; Application status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-APPROVED u1)
(define-constant STATUS-REJECTED u2)
(define-constant STATUS-PAID u3)

;; Data Variables
(define-data-var next-program-id uint u1)
(define-data-var next-application-id uint u1)
(define-data-var total-incentives-paid uint u0)
(define-data-var program-fund-balance uint u0)

;; Data Maps
(define-map incentive-programs
  { program-id: uint }
  {
    program-name: (string-ascii 100),
    administrator: principal,
    rebate-percentage: uint,
    max-rebate-amount: uint,
    eligible-categories: (list 10 (string-ascii 50)),
    program-budget: uint,
    remaining-budget: uint,
    start-date: uint,
    end-date: uint,
    active: bool,
    total-applications: uint
  }
)

(define-map rebate-applications
  { application-id: uint }
  {
    applicant: principal,
    program-id: uint,
    improvement-type: (string-ascii 50),
    improvement-cost: uint,
    estimated-savings: uint,
    application-date: uint,
    status: uint,
    rebate-amount: uint,
    reviewer: (optional principal),
    review-date: (optional uint),
    payment-date: (optional uint)
  }
)

(define-map user-applications
  { user: principal }
  {
    total-applications: uint,
    total-rebates-received: uint,
    total-estimated-savings: uint
  }
)

(define-map verified-contractors
  { contractor: principal }
  {
    verified: bool,
    verification-date: uint,
    specialties: (list 5 (string-ascii 50))
  }
)

(define-map energy-audits
  { audit-id: uint }
  {
    property-owner: principal,
    auditor: principal,
    audit-date: uint,
    baseline-consumption: uint,
    recommended-improvements: (list 10 (string-ascii 100)),
    estimated-total-savings: uint
  }
)

(define-data-var next-audit-id uint u1)

;; Private Functions
(define-private (is-program-administrator (program-id uint) (admin principal))
  (match (map-get? incentive-programs { program-id: program-id })
    program (is-eq (get administrator program) admin)
    false
  )
)

(define-private (calculate-rebate-amount (cost uint) (percentage uint) (max-amount uint))
  (let
    (
      (calculated-rebate (/ (* cost percentage) u100))
    )
    (if (<= calculated-rebate max-amount)
      calculated-rebate
      max-amount
    )
  )
)

(define-private (is-eligible-category (category (string-ascii 50)) (eligible-list (list 10 (string-ascii 50))))
  (is-some (index-of eligible-list category))
)

;; Public Functions

;; Create incentive program (contract owner only)
(define-public (create-incentive-program
  (program-name (string-ascii 100))
  (administrator principal)
  (rebate-percentage uint)
  (max-rebate-amount uint)
  (eligible-categories (list 10 (string-ascii 50)))
  (program-budget uint)
  (duration-blocks uint))
  (let
    (
      (program-id (var-get next-program-id))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> rebate-percentage u0) ERR-INVALID-PARAMETERS)
    (asserts! (<= rebate-percentage u100) ERR-INVALID-PARAMETERS)
    (asserts! (> max-rebate-amount u0) ERR-INVALID-PARAMETERS)
    (asserts! (> program-budget u0) ERR-INVALID-PARAMETERS)
    (asserts! (> duration-blocks u0) ERR-INVALID-PARAMETERS)

    (map-set incentive-programs
      { program-id: program-id }
      {
        program-name: program-name,
        administrator: administrator,
        rebate-percentage: rebate-percentage,
        max-rebate-amount: max-rebate-amount,
        eligible-categories: eligible-categories,
        program-budget: program-budget,
        remaining-budget: program-budget,
        start-date: block-height,
        end-date: (+ block-height duration-blocks),
        active: true,
        total-applications: u0
      }
    )

    (var-set next-program-id (+ program-id u1))

    (ok program-id)
  )
)

;; Fund incentive program
(define-public (fund-program (program-id uint) (amount uint))
  (let
    (
      (program (unwrap! (map-get? incentive-programs { program-id: program-id }) ERR-PROGRAM-NOT-FOUND))
    )
    (asserts! (is-program-administrator program-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)

    ;; Transfer funds to contract
    (try! (stx-transfer? amount tx-sender CONTRACT-OWNER))

    ;; Update program budget
    (map-set incentive-programs
      { program-id: program-id }
      (merge program {
        program-budget: (+ (get program-budget program) amount),
        remaining-budget: (+ (get remaining-budget program) amount)
      })
    )

    (var-set program-fund-balance (+ (var-get program-fund-balance) amount))

    (ok true)
  )
)

;; Submit rebate application
(define-public (submit-rebate-application
  (program-id uint)
  (improvement-type (string-ascii 50))
  (improvement-cost uint)
  (estimated-savings uint))
  (let
    (
      (program (unwrap! (map-get? incentive-programs { program-id: program-id }) ERR-PROGRAM-NOT-FOUND))
      (application-id (var-get next-application-id))
      (rebate-amount (calculate-rebate-amount improvement-cost (get rebate-percentage program) (get max-rebate-amount program)))
      (user-data (map-get? user-applications { user: tx-sender }))
    )
    (asserts! (get active program) ERR-PROGRAM-NOT-FOUND)
    (asserts! (<= block-height (get end-date program)) ERR-PROGRAM-NOT-FOUND)
    (asserts! (is-eligible-category improvement-type (get eligible-categories program)) ERR-INVALID-PARAMETERS)
    (asserts! (> improvement-cost u0) ERR-INVALID-AMOUNT)
    (asserts! (> estimated-savings u0) ERR-INVALID-AMOUNT)
    (asserts! (>= (get remaining-budget program) rebate-amount) ERR-INSUFFICIENT-FUNDS)

    ;; Create application
    (map-set rebate-applications
      { application-id: application-id }
      {
        applicant: tx-sender,
        program-id: program-id,
        improvement-type: improvement-type,
        improvement-cost: improvement-cost,
        estimated-savings: estimated-savings,
        application-date: block-height,
        status: STATUS-PENDING,
        rebate-amount: rebate-amount,
        reviewer: none,
        review-date: none,
        payment-date: none
      }
    )

    ;; Update program application count
    (map-set incentive-programs
      { program-id: program-id }
      (merge program { total-applications: (+ (get total-applications program) u1) })
    )

    ;; Update user application data
    (match user-data
      data (map-set user-applications
        { user: tx-sender }
        (merge data {
          total-applications: (+ (get total-applications data) u1),
          total-estimated-savings: (+ (get total-estimated-savings data) estimated-savings)
        })
      )
      (map-set user-applications
        { user: tx-sender }
        {
          total-applications: u1,
          total-rebates-received: u0,
          total-estimated-savings: estimated-savings
        }
      )
    )

    (var-set next-application-id (+ application-id u1))

    (ok application-id)
  )
)

;; Review rebate application (program administrator only)
(define-public (review-application (application-id uint) (approved bool))
  (let
    (
      (application (unwrap! (map-get? rebate-applications { application-id: application-id }) ERR-APPLICATION-NOT-FOUND))
      (program (unwrap! (map-get? incentive-programs { program-id: (get program-id application) }) ERR-PROGRAM-NOT-FOUND))
      (new-status (if approved STATUS-APPROVED STATUS-REJECTED))
    )
    (asserts! (is-program-administrator (get program-id application) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status application) STATUS-PENDING) ERR-APPLICATION-ALREADY-PROCESSED)

    ;; Update application status
    (map-set rebate-applications
      { application-id: application-id }
      (merge application {
        status: new-status,
        reviewer: (some tx-sender),
        review-date: (some block-height)
      })
    )

    ;; If approved, process payment
    (if approved
      (begin
        (asserts! (>= (get remaining-budget program) (get rebate-amount application)) ERR-INSUFFICIENT-FUNDS)

        ;; Transfer rebate to applicant
        (try! (stx-transfer? (get rebate-amount application) CONTRACT-OWNER (get applicant application)))

        ;; Update program budget
        (map-set incentive-programs
          { program-id: (get program-id application) }
          (merge program { remaining-budget: (- (get remaining-budget program) (get rebate-amount application)) })
        )

        ;; Update application payment status
        (map-set rebate-applications
          { application-id: application-id }
          (merge application {
            status: STATUS-PAID,
            payment-date: (some block-height)
          })
        )

        ;; Update user rebate total
        (let
          (
            (user-data (unwrap! (map-get? user-applications { user: (get applicant application) }) ERR-APPLICATION-NOT-FOUND))
          )
          (map-set user-applications
            { user: (get applicant application) }
            (merge user-data { total-rebates-received: (+ (get total-rebates-received user-data) (get rebate-amount application)) })
          )
        )

        ;; Update global totals
        (var-set total-incentives-paid (+ (var-get total-incentives-paid) (get rebate-amount application)))
        (var-set program-fund-balance (- (var-get program-fund-balance) (get rebate-amount application)))

        (ok (get rebate-amount application))
      )
      (ok u0)
    )
  )
)

;; Verify contractor
(define-public (verify-contractor (contractor principal) (specialties (list 5 (string-ascii 50))))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set verified-contractors
      { contractor: contractor }
      {
        verified: true,
        verification-date: block-height,
        specialties: specialties
      }
    )

    (ok true)
  )
)

;; Conduct energy audit
(define-public (conduct-energy-audit
  (property-owner principal)
  (baseline-consumption uint)
  (recommended-improvements (list 10 (string-ascii 100)))
  (estimated-total-savings uint))
  (let
    (
      (audit-id (var-get next-audit-id))
      (contractor-data (map-get? verified-contractors { contractor: tx-sender }))
    )
    (asserts! (is-some contractor-data) ERR-NOT-AUTHORIZED)
    (asserts! (> baseline-consumption u0) ERR-INVALID-PARAMETERS)
    (asserts! (> estimated-total-savings u0) ERR-INVALID-PARAMETERS)

    (map-set energy-audits
      { audit-id: audit-id }
      {
        property-owner: property-owner,
        auditor: tx-sender,
        audit-date: block-height,
        baseline-consumption: baseline-consumption,
        recommended-improvements: recommended-improvements,
        estimated-total-savings: estimated-total-savings
      }
    )

    (var-set next-audit-id (+ audit-id u1))

    (ok audit-id)
  )
)

;; Read-only Functions

(define-read-only (get-incentive-program (program-id uint))
  (map-get? incentive-programs { program-id: program-id })
)

(define-read-only (get-rebate-application (application-id uint))
  (map-get? rebate-applications { application-id: application-id })
)

(define-read-only (get-user-applications (user principal))
  (map-get? user-applications { user: user })
)

(define-read-only (get-contractor-info (contractor principal))
  (map-get? verified-contractors { contractor: contractor })
)

(define-read-only (get-energy-audit (audit-id uint))
  (map-get? energy-audits { audit-id: audit-id })
)

(define-read-only (get-total-incentives-paid)
  (var-get total-incentives-paid)
)

(define-read-only (get-program-fund-balance)
  (var-get program-fund-balance)
)

(define-read-only (calculate-potential-rebate (program-id uint) (improvement-cost uint))
  (match (map-get? incentive-programs { program-id: program-id })
    program (ok (calculate-rebate-amount improvement-cost (get rebate-percentage program) (get max-rebate-amount program)))
    ERR-PROGRAM-NOT-FOUND
  )
)
