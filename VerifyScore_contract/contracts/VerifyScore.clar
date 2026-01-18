;; title: VerifyScore
;; version: 1.0.0
;; summary: KYC Provider Reputation Contract
;; description: Measures verification accuracy, regulatory compliance, and false positive rates
;;              with audited baseline comparisons and score locking functionality.

;; ============================================
;; CONSTANTS
;; ============================================

;; Contract owner
(define-constant CONTRACT_OWNER tx-sender)

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_INPUT (err u103))
(define-constant ERR_SCORE_LOCKED (err u104))
(define-constant ERR_NOT_REGISTERED (err u105))
(define-constant ERR_INVALID_SCORE (err u106))
(define-constant ERR_LOCK_NOT_EXPIRED (err u107))
(define-constant ERR_ALREADY_AUDITOR (err u108))
(define-constant ERR_NOT_AUDITOR (err u109))

;; Score bounds (using basis points: 10000 = 100%)
(define-constant MAX_SCORE u10000)
(define-constant MIN_SCORE u0)

;; Default baseline scores (industry standards in basis points)
(define-constant DEFAULT_ACCURACY_BASELINE u9500)      ;; 95% accuracy baseline
(define-constant DEFAULT_COMPLIANCE_BASELINE u9800)    ;; 98% compliance baseline
(define-constant DEFAULT_FALSE_POSITIVE_BASELINE u200) ;; 2% false positive rate baseline

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Global baselines (can be updated by owner)
(define-data-var accuracy-baseline uint DEFAULT_ACCURACY_BASELINE)
(define-data-var compliance-baseline uint DEFAULT_COMPLIANCE_BASELINE)
(define-data-var false-positive-baseline uint DEFAULT_FALSE_POSITIVE_BASELINE)

;; Provider counter
(define-data-var provider-counter uint u0)

;; ============================================
;; DATA MAPS
;; ============================================

;; KYC Provider registration and metadata
(define-map providers
    principal
    {
        provider-id: uint,
        name: (string-ascii 64),
        registered-at: uint,
        is-active: bool
    }
)

;; Provider reputation scores
(define-map provider-scores
    principal
    {
        accuracy-score: uint,           ;; Verification accuracy (basis points)
        compliance-score: uint,         ;; Regulatory compliance (basis points)
        false-positive-rate: uint,      ;; False positive rate (basis points)
        total-verifications: uint,      ;; Total verifications performed
        successful-verifications: uint, ;; Successful verifications
        compliance-checks: uint,        ;; Total compliance checks
        compliance-passes: uint,        ;; Passed compliance checks
        false-positives: uint,          ;; Total false positives recorded
        last-updated: uint              ;; Last update block height
    }
)

;; Score locking mechanism
(define-map score-locks
    principal
    {
        is-locked: bool,
        locked-at: uint,
        lock-duration: uint,
        locked-by: principal,
        lock-reason: (string-ascii 128)
    }
)

;; Authorized auditors
(define-map auditors principal bool)

;; Audit history
(define-map audit-records
    { provider: principal, audit-id: uint }
    {
        auditor: principal,
        audit-time: uint,
        accuracy-at-audit: uint,
        compliance-at-audit: uint,
        false-positive-at-audit: uint,
        notes: (string-ascii 256),
        baseline-comparison: (string-ascii 32)
    }
)

;; Provider audit counter
(define-map provider-audit-counter principal uint)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender CONTRACT_OWNER)
)

;; Check if caller is an auditor
(define-private (is-auditor (account principal))
    (default-to false (map-get? auditors account))
)

;; Check if provider is registered
(define-private (is-registered (provider principal))
    (is-some (map-get? providers provider))
)

;; Check if provider's score is locked
(define-private (is-score-locked (provider principal))
    (match (map-get? score-locks provider)
        lock-data (and
            (get is-locked lock-data)
            (< stacks-block-height (+ (get locked-at lock-data) (get lock-duration lock-data)))
        )
        false
    )
)

;; Calculate accuracy score from verification data
(define-private (calculate-accuracy (successful uint) (total uint))
    (if (is-eq total u0)
        u0
        (/ (* successful MAX_SCORE) total)
    )
)

;; Calculate compliance score
(define-private (calculate-compliance (passes uint) (total uint))
    (if (is-eq total u0)
        u0
        (/ (* passes MAX_SCORE) total)
    )
)

;; Calculate false positive rate
(define-private (calculate-false-positive-rate (false-positives uint) (total uint))
    (if (is-eq total u0)
        u0
        (/ (* false-positives MAX_SCORE) total)
    )
)

;; Compare score against baseline
(define-private (get-baseline-status (score uint) (baseline uint) (is-lower-better bool))
    (if is-lower-better
        (if (<= score baseline) "ABOVE_BASELINE" "BELOW_BASELINE")
        (if (>= score baseline) "ABOVE_BASELINE" "BELOW_BASELINE")
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - ADMIN
;; ============================================

;; Register a new KYC provider
(define-public (register-provider (provider principal) (name (string-ascii 64)))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (not (is-registered provider)) ERR_ALREADY_EXISTS)
        (asserts! (> (len name) u0) ERR_INVALID_INPUT)

        (let ((new-id (+ (var-get provider-counter) u1)))
            ;; Register provider
            (map-set providers provider {
                provider-id: new-id,
                name: name,
                registered-at: stacks-block-height,
                is-active: true
            })

            ;; Initialize scores
            (map-set provider-scores provider {
                accuracy-score: u0,
                compliance-score: u0,
                false-positive-rate: u0,
                total-verifications: u0,
                successful-verifications: u0,
                compliance-checks: u0,
                compliance-passes: u0,
                false-positives: u0,
                last-updated: stacks-block-height
            })

            ;; Initialize audit counter
            (map-set provider-audit-counter provider u0)

            ;; Update counter
            (var-set provider-counter new-id)

            (ok new-id)
        )
    )
)

;; Add an auditor
(define-public (add-auditor (auditor principal))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (not (is-auditor auditor)) ERR_ALREADY_AUDITOR)
        (map-set auditors auditor true)
        (ok true)
    )
)

;; Remove an auditor
(define-public (remove-auditor (auditor principal))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (is-auditor auditor) ERR_NOT_AUDITOR)
        (map-delete auditors auditor)
        (ok true)
    )
)

;; Update baseline scores (owner only)
(define-public (update-baselines
    (new-accuracy-baseline uint)
    (new-compliance-baseline uint)
    (new-false-positive-baseline uint))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (<= new-accuracy-baseline MAX_SCORE) ERR_INVALID_SCORE)
        (asserts! (<= new-compliance-baseline MAX_SCORE) ERR_INVALID_SCORE)
        (asserts! (<= new-false-positive-baseline MAX_SCORE) ERR_INVALID_SCORE)

        (var-set accuracy-baseline new-accuracy-baseline)
        (var-set compliance-baseline new-compliance-baseline)
        (var-set false-positive-baseline new-false-positive-baseline)

        (ok true)
    )
)

;; Deactivate a provider
(define-public (deactivate-provider (provider principal))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (is-registered provider) ERR_NOT_REGISTERED)

        (match (map-get? providers provider)
            provider-data (begin
                (map-set providers provider (merge provider-data { is-active: false }))
                (ok true)
            )
            ERR_NOT_FOUND
        )
    )
)

;; Reactivate a provider
(define-public (reactivate-provider (provider principal))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (is-registered provider) ERR_NOT_REGISTERED)

        (match (map-get? providers provider)
            provider-data (begin
                (map-set providers provider (merge provider-data { is-active: true }))
                (ok true)
            )
            ERR_NOT_FOUND
        )
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - SCORE MANAGEMENT
;; ============================================

;; Record verification result
(define-public (record-verification (provider principal) (was-successful bool))
    (begin
        (asserts! (or (is-owner) (is-auditor tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (is-registered provider) ERR_NOT_REGISTERED)
        (asserts! (not (is-score-locked provider)) ERR_SCORE_LOCKED)

        (match (map-get? provider-scores provider)
            scores (let (
                (new-total (+ (get total-verifications scores) u1))
                (new-successful (if was-successful
                    (+ (get successful-verifications scores) u1)
                    (get successful-verifications scores)))
                (new-accuracy (calculate-accuracy new-successful new-total))
            )
                (map-set provider-scores provider (merge scores {
                    total-verifications: new-total,
                    successful-verifications: new-successful,
                    accuracy-score: new-accuracy,
                    last-updated: stacks-block-height
                }))
                (ok new-accuracy)
            )
            ERR_NOT_FOUND
        )
    )
)

;; Record compliance check result
(define-public (record-compliance-check (provider principal) (passed bool))
    (begin
        (asserts! (or (is-owner) (is-auditor tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (is-registered provider) ERR_NOT_REGISTERED)
        (asserts! (not (is-score-locked provider)) ERR_SCORE_LOCKED)

        (match (map-get? provider-scores provider)
            scores (let (
                (new-total (+ (get compliance-checks scores) u1))
                (new-passes (if passed
                    (+ (get compliance-passes scores) u1)
                    (get compliance-passes scores)))
                (new-compliance (calculate-compliance new-passes new-total))
            )
                (map-set provider-scores provider (merge scores {
                    compliance-checks: new-total,
                    compliance-passes: new-passes,
                    compliance-score: new-compliance,
                    last-updated: stacks-block-height
                }))
                (ok new-compliance)
            )
            ERR_NOT_FOUND
        )
    )
)

;; Record false positive
(define-public (record-false-positive (provider principal))
    (begin
        (asserts! (or (is-owner) (is-auditor tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (is-registered provider) ERR_NOT_REGISTERED)
        (asserts! (not (is-score-locked provider)) ERR_SCORE_LOCKED)

        (match (map-get? provider-scores provider)
            scores (let (
                (new-false-positives (+ (get false-positives scores) u1))
                (total-verifications (get total-verifications scores))
                (new-rate (calculate-false-positive-rate new-false-positives total-verifications))
            )
                (map-set provider-scores provider (merge scores {
                    false-positives: new-false-positives,
                    false-positive-rate: new-rate,
                    last-updated: stacks-block-height
                }))
                (ok new-rate)
            )
            ERR_NOT_FOUND
        )
    )
)

;; Batch update scores (for bulk operations)
(define-public (batch-update-scores
    (provider principal)
    (verifications uint)
    (successful uint)
    (comp-checks uint)
    (comp-passes uint)
    (false-pos uint))
    (begin
        (asserts! (or (is-owner) (is-auditor tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (is-registered provider) ERR_NOT_REGISTERED)
        (asserts! (not (is-score-locked provider)) ERR_SCORE_LOCKED)
        (asserts! (>= verifications successful) ERR_INVALID_INPUT)
        (asserts! (>= comp-checks comp-passes) ERR_INVALID_INPUT)
        (asserts! (>= verifications false-pos) ERR_INVALID_INPUT)

        (match (map-get? provider-scores provider)
            scores (let (
                (new-total-ver (+ (get total-verifications scores) verifications))
                (new-successful (+ (get successful-verifications scores) successful))
                (new-comp-checks (+ (get compliance-checks scores) comp-checks))
                (new-comp-passes (+ (get compliance-passes scores) comp-passes))
                (new-false-pos (+ (get false-positives scores) false-pos))
            )
                (map-set provider-scores provider {
                    accuracy-score: (calculate-accuracy new-successful new-total-ver),
                    compliance-score: (calculate-compliance new-comp-passes new-comp-checks),
                    false-positive-rate: (calculate-false-positive-rate new-false-pos new-total-ver),
                    total-verifications: new-total-ver,
                    successful-verifications: new-successful,
                    compliance-checks: new-comp-checks,
                    compliance-passes: new-comp-passes,
                    false-positives: new-false-pos,
                    last-updated: stacks-block-height
                })
                (ok true)
            )
            ERR_NOT_FOUND
        )
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - SCORE LOCKING
;; ============================================

;; Lock provider scores for audit
(define-public (lock-scores (provider principal) (duration uint) (reason (string-ascii 128)))
    (begin
        (asserts! (or (is-owner) (is-auditor tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (is-registered provider) ERR_NOT_REGISTERED)
        (asserts! (not (is-score-locked provider)) ERR_SCORE_LOCKED)
        (asserts! (> duration u0) ERR_INVALID_INPUT)

        (map-set score-locks provider {
            is-locked: true,
            locked-at: stacks-block-height,
            lock-duration: duration,
            locked-by: tx-sender,
            lock-reason: reason
        })

        (ok true)
    )
)

;; Unlock provider scores (only after lock expires or by owner)
(define-public (unlock-scores (provider principal))
    (begin
        (asserts! (is-registered provider) ERR_NOT_REGISTERED)

        (match (map-get? score-locks provider)
            lock-data (begin
                ;; Owner can unlock anytime, others must wait for expiry
                (asserts! (or
                    (is-owner)
                    (>= stacks-block-height (+ (get locked-at lock-data) (get lock-duration lock-data)))
                ) ERR_LOCK_NOT_EXPIRED)

                (map-set score-locks provider (merge lock-data { is-locked: false }))
                (ok true)
            )
            (ok true) ;; No lock exists
        )
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - AUDITING
;; ============================================

;; Create audit record with baseline comparison
(define-public (create-audit-record (provider principal) (notes (string-ascii 256)))
    (begin
        (asserts! (is-auditor tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-registered provider) ERR_NOT_REGISTERED)

        (match (map-get? provider-scores provider)
            scores (let (
                (audit-count (default-to u0 (map-get? provider-audit-counter provider)))
                (new-audit-id (+ audit-count u1))
                (accuracy (get accuracy-score scores))
                (compliance (get compliance-score scores))
                (false-pos-rate (get false-positive-rate scores))
                (accuracy-status (get-baseline-status accuracy (var-get accuracy-baseline) false))
                (compliance-status (get-baseline-status compliance (var-get compliance-baseline) false))
                (fp-status (get-baseline-status false-pos-rate (var-get false-positive-baseline) true))
            )
                ;; Determine overall baseline comparison
                (let ((overall-status (if (and
                        (is-eq accuracy-status "ABOVE_BASELINE")
                        (is-eq compliance-status "ABOVE_BASELINE")
                        (is-eq fp-status "ABOVE_BASELINE"))
                    "MEETS_ALL_BASELINES"
                    "BELOW_SOME_BASELINES")))

                    ;; Record audit
                    (map-set audit-records
                        { provider: provider, audit-id: new-audit-id }
                        {
                            auditor: tx-sender,
                            audit-time: stacks-block-height,
                            accuracy-at-audit: accuracy,
                            compliance-at-audit: compliance,
                            false-positive-at-audit: false-pos-rate,
                            notes: notes,
                            baseline-comparison: overall-status
                        }
                    )

                    ;; Update counter
                    (map-set provider-audit-counter provider new-audit-id)

                    (ok new-audit-id)
                )
            )
            ERR_NOT_FOUND
        )
    )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get provider information
(define-read-only (get-provider (provider principal))
    (map-get? providers provider)
)

;; Get provider scores
(define-read-only (get-provider-scores (provider principal))
    (map-get? provider-scores provider)
)

;; Get score lock status
(define-read-only (get-score-lock (provider principal))
    (map-get? score-locks provider)
)

;; Check if scores are currently locked
(define-read-only (are-scores-locked (provider principal))
    (is-score-locked provider)
)

;; Get current baselines
(define-read-only (get-baselines)
    {
        accuracy: (var-get accuracy-baseline),
        compliance: (var-get compliance-baseline),
        false-positive: (var-get false-positive-baseline)
    }
)

;; Get provider's baseline comparison
(define-read-only (get-baseline-comparison (provider principal))
    (match (map-get? provider-scores provider)
        scores (some {
            accuracy-status: (get-baseline-status
                (get accuracy-score scores)
                (var-get accuracy-baseline)
                false),
            compliance-status: (get-baseline-status
                (get compliance-score scores)
                (var-get compliance-baseline)
                false),
            false-positive-status: (get-baseline-status
                (get false-positive-rate scores)
                (var-get false-positive-baseline)
                true),
            accuracy-diff: (if (>= (get accuracy-score scores) (var-get accuracy-baseline))
                (- (get accuracy-score scores) (var-get accuracy-baseline))
                (- (var-get accuracy-baseline) (get accuracy-score scores))),
            compliance-diff: (if (>= (get compliance-score scores) (var-get compliance-baseline))
                (- (get compliance-score scores) (var-get compliance-baseline))
                (- (var-get compliance-baseline) (get compliance-score scores))),
            false-positive-diff: (if (>= (get false-positive-rate scores) (var-get false-positive-baseline))
                (- (get false-positive-rate scores) (var-get false-positive-baseline))
                (- (var-get false-positive-baseline) (get false-positive-rate scores)))
        })
        none
    )
)

;; Get composite reputation score (weighted average)
(define-read-only (get-composite-score (provider principal))
    (match (map-get? provider-scores provider)
        scores (let (
            (accuracy (get accuracy-score scores))
            (compliance (get compliance-score scores))
            (fp-rate (get false-positive-rate scores))
            ;; Invert false positive rate (lower is better)
            (fp-score (- MAX_SCORE fp-rate))
            ;; Weighted: 40% accuracy, 35% compliance, 25% false positive
            (weighted-score (/ (+ (+ (* accuracy u40) (* compliance u35)) (* fp-score u25)) u100))
        )
            (some weighted-score)
        )
        none
    )
)

;; Get audit record
(define-read-only (get-audit-record (provider principal) (audit-id uint))
    (map-get? audit-records { provider: provider, audit-id: audit-id })
)

;; Get provider's audit count
(define-read-only (get-audit-count (provider principal))
    (default-to u0 (map-get? provider-audit-counter provider))
)

;; Check if address is an auditor
(define-read-only (check-is-auditor (account principal))
    (is-auditor account)
)

;; Get total registered providers
(define-read-only (get-provider-count)
    (var-get provider-counter)
)

;; Check if provider meets all baselines
(define-read-only (meets-all-baselines (provider principal))
    (match (map-get? provider-scores provider)
        scores (and
            (>= (get accuracy-score scores) (var-get accuracy-baseline))
            (>= (get compliance-score scores) (var-get compliance-baseline))
            (<= (get false-positive-rate scores) (var-get false-positive-baseline))
        )
        false
    )
)
