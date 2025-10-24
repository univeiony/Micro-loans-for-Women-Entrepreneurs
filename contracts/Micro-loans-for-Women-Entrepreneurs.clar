(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_LOAN_NOT_FOUND (err u101))
(define-constant ERR_INSUFFICIENT_FUNDS (err u102))
(define-constant ERR_LOAN_ALREADY_ACTIVE (err u103))
(define-constant ERR_LOAN_ALREADY_REPAID (err u104))
(define-constant ERR_INVALID_AMOUNT (err u105))
(define-constant ERR_INVALID_DURATION (err u106))
(define-constant ERR_NOT_ENTREPRENEUR (err u107))
(define-constant ERR_LOAN_OVERDUE (err u108))
(define-constant ERR_MINIMUM_AMOUNT (err u109))
(define-constant ERR_MAXIMUM_AMOUNT (err u110))

(define-constant MIN_LOAN_AMOUNT u100)
(define-constant MAX_LOAN_AMOUNT u10000)
(define-constant MIN_DURATION_BLOCKS u144)
(define-constant MAX_DURATION_BLOCKS u14400)
(define-constant INTEREST_RATE u5)
(define-constant PLATFORM_FEE_RATE u2)

(define-data-var loan-counter uint u0)
(define-data-var total-loans-issued uint u0)
(define-data-var total-loans-repaid uint u0)
(define-data-var platform-balance uint u0)

(define-map loans
    uint
    {
        borrower: principal,
        amount: uint,
        interest-rate: uint,
        duration-blocks: uint,
        issued-at: uint,
        due-at: uint,
        repaid: bool,
        repaid-at: (optional uint),
        total-amount-due: uint,
    }
)

(define-map entrepreneurs
    principal
    {
        verified: bool,
        business-name: (string-ascii 50),
        category: (string-ascii 30),
        total-borrowed: uint,
        total-repaid: uint,
        loan-count: uint,
        reputation-score: uint,
    }
)

(define-map lenders
    principal
    {
        total-lent: uint,
        active-loans: uint,
        completed-loans: uint,
    }
)

(define-public (register-entrepreneur
        (business-name (string-ascii 50))
        (category (string-ascii 30))
    )
    (let ((entrepreneur-data (default-to {
            verified: false,
            business-name: "",
            category: "",
            total-borrowed: u0,
            total-repaid: u0,
            loan-count: u0,
            reputation-score: u100,
        }
            (map-get? entrepreneurs tx-sender)
        )))
        (ok (map-set entrepreneurs tx-sender
            (merge entrepreneur-data {
                business-name: business-name,
                category: category,
                verified: true,
            })
        ))
    )
)

(define-public (verify-entrepreneur (entrepreneur principal))
    (if (is-eq tx-sender CONTRACT_OWNER)
        (let ((entrepreneur-data (unwrap! (map-get? entrepreneurs entrepreneur) ERR_NOT_ENTREPRENEUR)))
            (ok (map-set entrepreneurs entrepreneur
                (merge entrepreneur-data { verified: true })
            ))
        )
        ERR_NOT_AUTHORIZED
    )
)

(define-public (request-loan
        (amount uint)
        (duration-blocks uint)
    )
    (let (
            (loan-id (+ (var-get loan-counter) u1))
            (current-block burn-block-height)
            (due-block (+ current-block duration-blocks))
            (total-due (+ amount (/ (* amount INTEREST_RATE) u100)))
            (entrepreneur (unwrap! (map-get? entrepreneurs tx-sender) ERR_NOT_ENTREPRENEUR))
        )
        (asserts! (get verified entrepreneur) ERR_NOT_ENTREPRENEUR)
        (asserts! (>= amount MIN_LOAN_AMOUNT) ERR_MINIMUM_AMOUNT)
        (asserts! (<= amount MAX_LOAN_AMOUNT) ERR_MAXIMUM_AMOUNT)
        (asserts! (>= duration-blocks MIN_DURATION_BLOCKS) ERR_INVALID_DURATION)
        (asserts! (<= duration-blocks MAX_DURATION_BLOCKS) ERR_INVALID_DURATION)

        (map-set loans loan-id {
            borrower: tx-sender,
            amount: amount,
            interest-rate: INTEREST_RATE,
            duration-blocks: duration-blocks,
            issued-at: current-block,
            due-at: due-block,
            repaid: false,
            repaid-at: none,
            total-amount-due: total-due,
        })

        (var-set loan-counter loan-id)
        (var-set total-loans-issued (+ (var-get total-loans-issued) u1))

        (map-set entrepreneurs tx-sender
            (merge entrepreneur {
                total-borrowed: (+ (get total-borrowed entrepreneur) amount),
                loan-count: (+ (get loan-count entrepreneur) u1),
            })
        )

        (ok loan-id)
    )
)

(define-public (fund-loan (loan-id uint))
    (let ((loan (unwrap! (map-get? loans loan-id) ERR_LOAN_NOT_FOUND)))
        (asserts! (not (get repaid loan)) ERR_LOAN_ALREADY_REPAID)

        (try! (stx-transfer? (get amount loan) tx-sender (get borrower loan)))

        (let ((lender-data (default-to {
                total-lent: u0,
                active-loans: u0,
                completed-loans: u0,
            }
                (map-get? lenders tx-sender)
            )))
            (map-set lenders tx-sender
                (merge lender-data {
                    total-lent: (+ (get total-lent lender-data) (get amount loan)),
                    active-loans: (+ (get active-loans lender-data) u1),
                })
            )
        )

        (ok true)
    )
)

(define-public (repay-loan (loan-id uint))
    (let ((loan (unwrap! (map-get? loans loan-id) ERR_LOAN_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get borrower loan)) ERR_NOT_AUTHORIZED)
        (asserts! (not (get repaid loan)) ERR_LOAN_ALREADY_REPAID)

        (let (
                (platform-fee (/ (* (get total-amount-due loan) PLATFORM_FEE_RATE) u100))
                (lender-amount (- (get total-amount-due loan) platform-fee))
                (current-block burn-block-height)
                (entrepreneur (unwrap! (map-get? entrepreneurs tx-sender) ERR_NOT_ENTREPRENEUR))
            )
            (try! (stx-transfer? platform-fee tx-sender CONTRACT_OWNER))
            (var-set platform-balance (+ (var-get platform-balance) platform-fee))

            (map-set loans loan-id
                (merge loan {
                    repaid: true,
                    repaid-at: (some current-block),
                })
            )

            (var-set total-loans-repaid (+ (var-get total-loans-repaid) u1))

            (let ((new-reputation (if (<= current-block (get due-at loan))
                    (let ((score-increase (+ (get reputation-score entrepreneur) u10)))
                        (if (> score-increase u200)
                            u200
                            score-increase
                        )
                    )
                    (let ((score-decrease (- (get reputation-score entrepreneur) u20)))
                        (if (< score-decrease u50)
                            u50
                            score-decrease
                        )
                    )
                )))
                (map-set entrepreneurs tx-sender
                    (merge entrepreneur {
                        total-repaid: (+ (get total-repaid entrepreneur)
                            (get total-amount-due loan)
                        ),
                        reputation-score: new-reputation,
                    })
                )
            )

            (ok true)
        )
    )
)

(define-public (withdraw-platform-fees)
    (if (is-eq tx-sender CONTRACT_OWNER)
        (let ((balance (var-get platform-balance)))
            (var-set platform-balance u0)
            (stx-transfer? balance (as-contract tx-sender) CONTRACT_OWNER)
        )
        ERR_NOT_AUTHORIZED
    )
)

(define-read-only (get-loan-details (loan-id uint))
    (map-get? loans loan-id)
)

(define-read-only (get-entrepreneur-profile (entrepreneur principal))
    (map-get? entrepreneurs entrepreneur)
)

(define-read-only (get-lender-profile (lender principal))
    (map-get? lenders lender)
)

(define-read-only (get-platform-stats)
    {
        total-loans-issued: (var-get total-loans-issued),
        total-loans-repaid: (var-get total-loans-repaid),
        platform-balance: (var-get platform-balance),
        loan-counter: (var-get loan-counter),
    }
)

(define-read-only (calculate-loan-amount (principal-amount uint))
    (+ principal-amount (/ (* principal-amount INTEREST_RATE) u100))
)

(define-read-only (is-loan-overdue (loan-id uint))
    (match (map-get? loans loan-id)
        loan (and
            (not (get repaid loan))
            (> burn-block-height (get due-at loan))
        )
        false
    )
)

(define-read-only (get-entrepreneur-loans (entrepreneur principal))
    (let ((loan-ids (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10)))
        (filter is-entrepreneur-loan loan-ids)
    )
)

(define-private (is-entrepreneur-loan (loan-id uint))
    (match (map-get? loans loan-id)
        loan (is-eq (get borrower loan) tx-sender)
        false
    )
)

(define-read-only (get-contract-info)
    {
        min-loan-amount: MIN_LOAN_AMOUNT,
        max-loan-amount: MAX_LOAN_AMOUNT,
        min-duration-blocks: MIN_DURATION_BLOCKS,
        max-duration-blocks: MAX_DURATION_BLOCKS,
        interest-rate: INTEREST_RATE,
        platform-fee-rate: PLATFORM_FEE_RATE,
    }
)

(define-constant ERR_LOAN_ALREADY_FUNDED (err u200))
(define-constant ERR_LOAN_NOT_FUNDED (err u201))
(define-constant ERR_AMOUNT_MISMATCH (err u202))
(define-constant ERR_LOAN_ALREADY_REPAID_SECURE (err u203))

(define-data-var secure-loan-counter uint u0)

(define-map secure-loans
    uint
    {
        borrower: principal,
        principal-amount: uint,
        lender: (optional principal),
        funded: bool,
        repaid: bool,
        due-height: uint,
    }
)

(define-public (create-secure-loan (principal-amount uint) (duration-blocks uint))
    (let (
            (loan-id (+ (var-get secure-loan-counter) u1))
            (due-block (+ burn-block-height duration-blocks))
        )
        (asserts! (>= principal-amount MIN_LOAN_AMOUNT) ERR_MINIMUM_AMOUNT)
        (asserts! (<= principal-amount MAX_LOAN_AMOUNT) ERR_MAXIMUM_AMOUNT)
        (asserts! (>= duration-blocks MIN_DURATION_BLOCKS) ERR_INVALID_DURATION)
        (asserts! (<= duration-blocks MAX_DURATION_BLOCKS) ERR_INVALID_DURATION)
        
        (map-set secure-loans loan-id {
            borrower: tx-sender,
            principal-amount: principal-amount,
            lender: none,
            funded: false,
            repaid: false,
            due-height: due-block,
        })
        
        (var-set secure-loan-counter loan-id)
        (ok loan-id)
    )
)

(define-public (lender-fund (loan-id uint) (amount uint))
    (let ((loan (unwrap! (map-get? secure-loans loan-id) ERR_LOAN_NOT_FOUND)))
        (asserts! (not (get funded loan)) ERR_LOAN_ALREADY_FUNDED)
        (asserts! (is-eq amount (get principal-amount loan)) ERR_AMOUNT_MISMATCH)
        
        (try! (stx-transfer? amount tx-sender (get borrower loan)))
        
        (map-set secure-loans loan-id
            (merge loan {
                lender: (some tx-sender),
                funded: true,
            })
        )
        
        (ok true)
    )
)

(define-public (borrower-repay (loan-id uint) (repay-amount uint))
    (let ((loan (unwrap! (map-get? secure-loans loan-id) ERR_LOAN_NOT_FOUND)))
        (asserts! (get funded loan) ERR_LOAN_NOT_FUNDED)
        (asserts! (not (get repaid loan)) ERR_LOAN_ALREADY_REPAID_SECURE)
        (asserts! (is-eq tx-sender (get borrower loan)) ERR_NOT_AUTHORIZED)
        
        (let (
                (loan-lender (unwrap! (get lender loan) ERR_LOAN_NOT_FUNDED))
                (expected-amount (+ (get principal-amount loan) (/ (* (get principal-amount loan) INTEREST_RATE) u100)))
            )
            (asserts! (is-eq repay-amount expected-amount) ERR_AMOUNT_MISMATCH)
            
            (try! (stx-transfer? repay-amount tx-sender loan-lender))
            
            (map-set secure-loans loan-id
                (merge loan { repaid: true })
            )
            
            (ok true)
        )
    )
)

(define-read-only (get-secure-loan (loan-id uint))
    (map-get? secure-loans loan-id)
)

(define-read-only (get-loan-lender (loan-id uint))
    (match (map-get? secure-loans loan-id)
        loan (get lender loan)
        none
    )
)
