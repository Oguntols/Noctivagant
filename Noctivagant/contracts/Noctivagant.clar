;; Noctivagant - Food Safety Network
;; Farm-to-table tracking with quality certifications on Stacks blockchain
;; Version: 1.0.0

;; ========================================
;; CONSTANTS & ERROR CODES
;; ========================================

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-EXISTS (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-INVALID-STAGE (err u104))
(define-constant ERR-CERTIFICATION-EXPIRED (err u105))
(define-constant ERR-INSUFFICIENT-STAKE (err u106))
(define-constant ERR-BATCH-CONTAMINATED (err u107))
(define-constant ERR-INVALID-RATING (err u108))
(define-constant ERR-ALREADY-CERTIFIED (err u109))
(define-constant ERR-NOT-CERTIFIED (err u110))
(define-constant ERR-INVALID-TEMPERATURE (err u111))
(define-constant ERR-INVALID-QUANTITY (err u112))
(define-constant ERR-TRANSFER-FAILED (err u113))
(define-constant ERR-STAKE-LOCKED (err u114))

(define-constant CONTRACT-OWNER tx-sender)

(define-constant ROLE-FARMER u1)
(define-constant ROLE-PROCESSOR u2)
(define-constant ROLE-DISTRIBUTOR u3)
(define-constant ROLE-RETAILER u4)
(define-constant ROLE-CERTIFIER u5)
(define-constant ROLE-INSPECTOR u6)

(define-constant STAGE-FARM u1)
(define-constant STAGE-PROCESSING u2)
(define-constant STAGE-DISTRIBUTION u3)
(define-constant STAGE-RETAIL u4)
(define-constant STAGE-COMPLETED u5)

(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-RECALLED u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-CONTAMINATED u4)

(define-constant CERT-ORGANIC u1)
(define-constant CERT-NON-GMO u2)
(define-constant CERT-FAIR-TRADE u3)
(define-constant CERT-HALAL u4)
(define-constant CERT-KOSHER u5)
(define-constant CERT-HACCP u6)

(define-constant STAKE-FARMER u10000000)
(define-constant STAKE-PROCESSOR u20000000)
(define-constant STAKE-DISTRIBUTOR u15000000)
(define-constant STAKE-RETAILER u10000000)
(define-constant STAKE-CERTIFIER u50000000)

(define-constant CERT-VALIDITY-PERIOD u43200)

(define-constant TEMP-MIN-FROZEN -200)
(define-constant TEMP-MAX-FROZEN 0)
(define-constant TEMP-MIN-REFRIGERATED 10)
(define-constant TEMP-MAX-REFRIGERATED 80)
(define-constant TEMP-MAX-AMBIENT 250)

;; ========================================
;; DATA MAPS
;; ========================================

(define-map participants principal {
    role: uint,
    registered-at: uint,
    stake-amount: uint,
    reputation-score: uint,
    active-batches: uint,
    completed-batches: uint,
    violations: uint,
    is-active: bool
})

(define-map food-batches uint {
    product-name: (string-ascii 100),
    producer: principal,
    current-holder: principal,
    current-stage: uint,
    status: uint,
    quantity: uint,
    unit: (string-ascii 20),
    origin-location: (string-ascii 100),
    production-date: uint,
    expiry-date: uint,
    created-at: uint,
    updated-at: uint
})

(define-map batch-checkpoints {batch-id: uint, checkpoint-id: uint} {
    stage: uint,
    handler: principal,
    location: (string-ascii 100),
    temperature: int,
    humidity: uint,
    timestamp: uint,
    notes: (string-ascii 500),
    verified: bool
})

(define-map batch-certifications {batch-id: uint, cert-type: uint} {
    certifier: principal,
    issued-at: uint,
    expires-at: uint,
    certification-id: (string-ascii 100),
    is-valid: bool
})

(define-map certifier-credentials {certifier: principal, cert-type: uint} {
    accreditation-body: (string-ascii 100),
    license-number: (string-ascii 50),
    issued-at: uint,
    expires-at: uint,
    is-active: bool
})

(define-map inspection-reports {batch-id: uint, report-id: uint} {
    inspector: principal,
    inspection-date: uint,
    passed: bool,
    score: uint,
    findings: (string-ascii 1000),
    samples-tested: uint
})

(define-map consumer-feedback {batch-id: uint, consumer: principal} {
    rating: uint,
    timestamp: uint,
    comment: (string-ascii 500),
    verified-purchase: bool
})

(define-map batch-recalls uint {
    initiated-by: principal,
    reason: (string-ascii 500),
    recall-date: uint,
    affected-parties: (list 50 principal),
    resolved: bool
})

(define-map batch-transfers {batch-id: uint, transfer-id: uint} {
    from: principal,
    to: principal,
    stage-from: uint,
    stage-to: uint,
    timestamp: uint,
    quantity: uint
})

;; ========================================
;; DATA VARIABLES
;; ========================================

(define-data-var batch-nonce uint u0)
(define-data-var checkpoint-nonce uint u0)
(define-data-var report-nonce uint u0)
(define-data-var transfer-nonce uint u0)
(define-data-var platform-fee-percentage uint u100)
(define-data-var total-batches-created uint u0)
(define-data-var total-certifications-issued uint u0)

;; ========================================
;; PRIVATE FUNCTIONS
;; ========================================

(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (get-participant-role (participant principal))
    (match (map-get? participants participant)
        entry (some (get role entry))
        none
    )
)

(define-private (is-participant-active (participant principal))
    (match (map-get? participants participant)
        entry (get is-active entry)
        false
    )
)

(define-private (increment-batch-nonce)
    (let ((current (var-get batch-nonce)))
        (var-set batch-nonce (+ current u1))
        current
    )
)

(define-private (increment-checkpoint-nonce)
    (let ((current (var-get checkpoint-nonce)))
        (var-set checkpoint-nonce (+ current u1))
        current
    )
)

(define-private (increment-report-nonce)
    (let ((current (var-get report-nonce)))
        (var-set report-nonce (+ current u1))
        current
    )
)

(define-private (increment-transfer-nonce)
    (let ((current (var-get transfer-nonce)))
        (var-set transfer-nonce (+ current u1))
        current
    )
)

(define-private (is-valid-temperature (temp int) (stage uint))
    (if (is-eq stage STAGE-DISTRIBUTION)
        (and (>= temp TEMP-MIN-REFRIGERATED) (<= temp TEMP-MAX-REFRIGERATED))
        (and (>= temp TEMP-MIN-FROZEN) (<= temp TEMP-MAX-AMBIENT))
    )
)

(define-private (update-participant-reputation (participant principal) (adjustment int))
    (match (map-get? participants participant)
        entry 
        (let ((current-score (get reputation-score entry)))
            (map-set participants participant
                (merge entry {
                    reputation-score: (if (< adjustment 0)
                        (if (> current-score (to-uint (- 0 adjustment)))
                            (- current-score (to-uint (- 0 adjustment)))
                            u0
                        )
                        (+ current-score (to-uint adjustment))
                    )
                })
            )
        )
        false
    )
)

;; ========================================
;; PARTICIPANT MANAGEMENT
;; ========================================

(define-public (register-participant (role uint) (stake-amount uint))
    (let (
        (caller tx-sender)
        (required-stake (if (is-eq role ROLE-FARMER) STAKE-FARMER
            (if (is-eq role ROLE-PROCESSOR) STAKE-PROCESSOR
                (if (is-eq role ROLE-DISTRIBUTOR) STAKE-DISTRIBUTOR
                    (if (is-eq role ROLE-RETAILER) STAKE-RETAILER STAKE-CERTIFIER)))))
    )
        (asserts! (is-none (map-get? participants caller)) ERR-ALREADY-EXISTS)
        (asserts! (>= stake-amount required-stake) ERR-INSUFFICIENT-STAKE)
        (asserts! (or (is-eq role ROLE-FARMER) (is-eq role ROLE-PROCESSOR) 
                      (is-eq role ROLE-DISTRIBUTOR) (is-eq role ROLE-RETAILER)
                      (is-eq role ROLE-CERTIFIER) (is-eq role ROLE-INSPECTOR)) ERR-INVALID-STATUS)
        
        (try! (stx-transfer? stake-amount caller (as-contract tx-sender)))
        
        (ok (map-set participants caller {
            role: role,
            registered-at: stacks-block-height,
            stake-amount: stake-amount,
            reputation-score: u100,
            active-batches: u0,
            completed-batches: u0,
            violations: u0,
            is-active: true
        }))
    )
)

(define-public (increase-stake (additional-amount uint))
    (let ((caller tx-sender))
        (match (map-get? participants caller)
            entry (begin
                (try! (stx-transfer? additional-amount caller (as-contract tx-sender)))
                (map-set participants caller
                    (merge entry {stake-amount: (+ (get stake-amount entry) additional-amount)}))
                (ok true))
            ERR-NOT-FOUND
        )
    )
)

(define-public (withdraw-stake (amount uint))
    (let ((caller tx-sender))
        (match (map-get? participants caller)
            entry (begin
                (asserts! (is-eq (get active-batches entry) u0) ERR-STAKE-LOCKED)
                (asserts! (<= amount (get stake-amount entry)) ERR-INSUFFICIENT-STAKE)
                (try! (as-contract (stx-transfer? amount tx-sender caller)))
                (map-set participants caller
                    (merge entry {stake-amount: (- (get stake-amount entry) amount)}))
                (ok true))
            ERR-NOT-FOUND
        )
    )
)

;; ========================================
;; BATCH MANAGEMENT
;; ========================================

(define-public (create-batch 
    (product-name (string-ascii 100))
    (quantity uint)
    (unit (string-ascii 20))
    (origin-location (string-ascii 100))
    (expiry-date uint)
)
    (let ((caller tx-sender) (batch-id (increment-batch-nonce)))
        (asserts! (is-participant-active caller) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (unwrap! (get-participant-role caller) ERR-NOT-AUTHORIZED) ROLE-FARMER) 
                  ERR-NOT-AUTHORIZED)
        (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
        
        (map-set food-batches batch-id {
            product-name: product-name,
            producer: caller,
            current-holder: caller,
            current-stage: STAGE-FARM,
            status: STATUS-ACTIVE,
            quantity: quantity,
            unit: unit,
            origin-location: origin-location,
            production-date: stacks-block-height,
            expiry-date: expiry-date,
            created-at: stacks-block-height,
            updated-at: stacks-block-height
        })
        
        (match (map-get? participants caller)
            entry (map-set participants caller
                (merge entry {active-batches: (+ (get active-batches entry) u1)}))
            false
        )
        
        (var-set total-batches-created (+ (var-get total-batches-created) u1))
        (ok batch-id)
    )
)

(define-public (add-checkpoint
    (batch-id uint)
    (location (string-ascii 100))
    (temperature int)
    (humidity uint)
    (notes (string-ascii 500))
)
    (let ((caller tx-sender) (checkpoint-id (increment-checkpoint-nonce)))
        (match (map-get? food-batches batch-id)
            batch (begin
                (asserts! (is-eq (get current-holder batch) caller) ERR-NOT-AUTHORIZED)
                (asserts! (is-eq (get status batch) STATUS-ACTIVE) ERR-INVALID-STATUS)
                (asserts! (is-valid-temperature temperature (get current-stage batch)) ERR-INVALID-TEMPERATURE)
                
                (map-set batch-checkpoints {batch-id: batch-id, checkpoint-id: checkpoint-id} {
                    stage: (get current-stage batch),
                    handler: caller,
                    location: location,
                    temperature: temperature,
                    humidity: humidity,
                    timestamp: stacks-block-height,
                    notes: notes,
                    verified: false
                })
                
                (map-set food-batches batch-id (merge batch {updated-at: stacks-block-height}))
                (ok checkpoint-id))
            ERR-NOT-FOUND
        )
    )
)

(define-public (transfer-batch (batch-id uint) (new-holder principal) (new-stage uint))
    (let ((caller tx-sender) (transfer-id (increment-transfer-nonce)))
        (match (map-get? food-batches batch-id)
            batch (begin
                (asserts! (is-eq (get current-holder batch) caller) ERR-NOT-AUTHORIZED)
                (asserts! (is-eq (get status batch) STATUS-ACTIVE) ERR-INVALID-STATUS)
                (asserts! (is-participant-active new-holder) ERR-NOT-AUTHORIZED)
                (asserts! (> new-stage (get current-stage batch)) ERR-INVALID-STAGE)
                (asserts! (<= new-stage STAGE-COMPLETED) ERR-INVALID-STAGE)
                
                (map-set batch-transfers {batch-id: batch-id, transfer-id: transfer-id} {
                    from: caller,
                    to: new-holder,
                    stage-from: (get current-stage batch),
                    stage-to: new-stage,
                    timestamp: stacks-block-height,
                    quantity: (get quantity batch)
                })
                
                (map-set food-batches batch-id
                    (merge batch {
                        current-holder: new-holder,
                        current-stage: new-stage,
                        updated-at: stacks-block-height,
                        status: (if (is-eq new-stage STAGE-COMPLETED) STATUS-COMPLETED (get status batch))
                    })
                )
                
                (match (map-get? participants caller)
                    from-entry (map-set participants caller
                        (merge from-entry {
                            active-batches: (- (get active-batches from-entry) u1),
                            completed-batches: (if (is-eq new-stage STAGE-COMPLETED)
                                (+ (get completed-batches from-entry) u1)
                                (get completed-batches from-entry))
                        }))
                    false
                )
                
                (match (map-get? participants new-holder)
                    to-entry (map-set participants new-holder
                        (merge to-entry {
                            active-batches: (if (is-eq new-stage STAGE-COMPLETED)
                                (get active-batches to-entry)
                                (+ (get active-batches to-entry) u1))
                        }))
                    false
                )
                
                (ok transfer-id))
            ERR-NOT-FOUND
        )
    )
)

;; ========================================
;; CERTIFICATION MANAGEMENT
;; ========================================

(define-public (register-certifier
    (cert-type uint)
    (accreditation-body (string-ascii 100))
    (license-number (string-ascii 50))
    (expiry-blocks uint)
)
    (let ((caller tx-sender))
        (asserts! (is-participant-active caller) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (unwrap! (get-participant-role caller) ERR-NOT-AUTHORIZED) ROLE-CERTIFIER)
                  ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? certifier-credentials {certifier: caller, cert-type: cert-type}))
                  ERR-ALREADY-CERTIFIED)
        
        (map-set certifier-credentials {certifier: caller, cert-type: cert-type} {
            accreditation-body: accreditation-body,
            license-number: license-number,
            issued-at: stacks-block-height,
            expires-at: (+ stacks-block-height expiry-blocks),
            is-active: true
        })
        (ok true)
    )
)

(define-public (issue-certification
    (batch-id uint)
    (cert-type uint)
    (certification-id (string-ascii 100))
)
    (let ((caller tx-sender))
        (asserts! (is-participant-active caller) ERR-NOT-AUTHORIZED)
        
        (match (map-get? certifier-credentials {certifier: caller, cert-type: cert-type})
            cred (begin
                (asserts! (get is-active cred) ERR-NOT-CERTIFIED)
                (asserts! (> (get expires-at cred) stacks-block-height) ERR-CERTIFICATION-EXPIRED)
                
                (match (map-get? food-batches batch-id)
                    batch (begin
                        (asserts! (is-eq (get status batch) STATUS-ACTIVE) ERR-INVALID-STATUS)
                        
                        (map-set batch-certifications {batch-id: batch-id, cert-type: cert-type} {
                            certifier: caller,
                            issued-at: stacks-block-height,
                            expires-at: (+ stacks-block-height CERT-VALIDITY-PERIOD),
                            certification-id: certification-id,
                            is-valid: true
                        })
                        
                        (var-set total-certifications-issued 
                                (+ (var-get total-certifications-issued) u1))
                        (ok true))
                    ERR-NOT-FOUND
                ))
            ERR-NOT-CERTIFIED
        )
    )
)

(define-public (revoke-certification (batch-id uint) (cert-type uint))
    (let ((caller tx-sender))
        (match (map-get? batch-certifications {batch-id: batch-id, cert-type: cert-type})
            cert (begin
                (asserts! (is-eq (get certifier cert) caller) ERR-NOT-AUTHORIZED)
                (map-set batch-certifications {batch-id: batch-id, cert-type: cert-type}
                    (merge cert {is-valid: false}))
                (ok true))
            ERR-NOT-FOUND
        )
    )
)

;; ========================================
;; QUALITY & INSPECTION
;; ========================================

(define-public (submit-inspection-report
    (batch-id uint)
    (passed bool)
    (score uint)
    (findings (string-ascii 1000))
    (samples-tested uint)
)
    (let ((caller tx-sender) (report-id (increment-report-nonce)))
        (asserts! (is-participant-active caller) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (unwrap! (get-participant-role caller) ERR-NOT-AUTHORIZED) ROLE-INSPECTOR)
                  ERR-NOT-AUTHORIZED)
        (asserts! (<= score u100) ERR-INVALID-RATING)
        
        (match (map-get? food-batches batch-id)
            batch (begin
                (asserts! (is-eq (get status batch) STATUS-ACTIVE) ERR-INVALID-STATUS)
                
                (map-set inspection-reports {batch-id: batch-id, report-id: report-id} {
                    inspector: caller,
                    inspection-date: stacks-block-height,
                    passed: passed,
                    score: score,
                    findings: findings,
                    samples-tested: samples-tested
                })
                
                (if (not passed)
                    (begin
                        (map-set food-batches batch-id
                            (merge batch {status: STATUS-CONTAMINATED, updated-at: stacks-block-height}))
                        (update-participant-reputation (get current-holder batch) -20))
                    true
                )
                (ok report-id))
            ERR-NOT-FOUND
        )
    )
)

(define-public (submit-consumer-feedback
    (batch-id uint)
    (rating uint)
    (comment (string-ascii 500))
    (verified-purchase bool)
)
    (let ((caller tx-sender))
        (asserts! (<= rating u5) ERR-INVALID-RATING)
        (asserts! (>= rating u1) ERR-INVALID-RATING)
        
        (match (map-get? food-batches batch-id)
            batch (begin
                (map-set consumer-feedback {batch-id: batch-id, consumer: caller} {
                    rating: rating,
                    timestamp: stacks-block-height,
                    comment: comment,
                    verified-purchase: verified-purchase
                })
                
                (let ((rep-change (if (>= rating u4) 5 (if (is-eq rating u3) 0 -5))))
                    (update-participant-reputation (get producer batch) rep-change))
                (ok true))
            ERR-NOT-FOUND
        )
    )
)

;; ========================================
;; RECALL MANAGEMENT
;; ========================================

(define-public (initiate-recall
    (batch-id uint)
    (reason (string-ascii 500))
    (affected-parties (list 50 principal))
)
    (let ((caller tx-sender))
        (match (map-get? food-batches batch-id)
            batch (begin
                (asserts! (or (is-eq caller (get producer batch))
                            (is-eq caller (get current-holder batch))
                            (is-contract-owner)) ERR-NOT-AUTHORIZED)
                (asserts! (is-eq (get status batch) STATUS-ACTIVE) ERR-INVALID-STATUS)
                
                (map-set food-batches batch-id
                    (merge batch {status: STATUS-RECALLED, updated-at: stacks-block-height}))
                
                (map-set batch-recalls batch-id {
                    initiated-by: caller,
                    reason: reason,
                    recall-date: stacks-block-height,
                    affected-parties: affected-parties,
                    resolved: false
                })
                
                (update-participant-reputation (get producer batch) -30)
                (update-participant-reputation (get current-holder batch) -20)
                (ok true))
            ERR-NOT-FOUND
        )
    )
)

(define-public (resolve-recall (batch-id uint))
    (let ((caller tx-sender))
        (match (map-get? batch-recalls batch-id)
            recall (begin
                (asserts! (or (is-eq caller (get initiated-by recall)) (is-contract-owner))
                          ERR-NOT-AUTHORIZED)
                (map-set batch-recalls batch-id (merge recall {resolved: true}))
                (ok true))
            ERR-NOT-FOUND
        )
    )
)

;; ========================================
;; BATCH LIFECYCLE
;; ========================================

(define-public (split-batch
    (original-batch-id uint)
    (split-quantity uint)
    (new-product-name (string-ascii 100))
)
    (let ((caller tx-sender) (new-batch-id (increment-batch-nonce)))
        (match (map-get? food-batches original-batch-id)
            batch (begin
                (asserts! (is-eq (get current-holder batch) caller) ERR-NOT-AUTHORIZED)
                (asserts! (is-eq (get status batch) STATUS-ACTIVE) ERR-INVALID-STATUS)
                (asserts! (> split-quantity u0) ERR-INVALID-QUANTITY)
                (asserts! (< split-quantity (get quantity batch)) ERR-INVALID-QUANTITY)
                
                (map-set food-batches original-batch-id
                    (merge batch {
                        quantity: (- (get quantity batch) split-quantity),
                        updated-at: stacks-block-height
                    }))
                
                (map-set food-batches new-batch-id {
                    product-name: new-product-name,
                    producer: (get producer batch),
                    current-holder: caller,
                    current-stage: (get current-stage batch),
                    status: STATUS-ACTIVE,
                    quantity: split-quantity,
                    unit: (get unit batch),
                    origin-location: (get origin-location batch),
                    production-date: (get production-date batch),
                    expiry-date: (get expiry-date batch),
                    created-at: stacks-block-height,
                    updated-at: stacks-block-height
                })
                
                (var-set total-batches-created (+ (var-get total-batches-created) u1))
                (ok new-batch-id))
            ERR-NOT-FOUND
        )
    )
)

(define-public (merge-batches
    (batch-id-1 uint)
    (batch-id-2 uint)
    (merged-product-name (string-ascii 100))
)
    (let ((caller tx-sender) (merged-batch-id (increment-batch-nonce)))
        (match (map-get? food-batches batch-id-1)
            batch1 (match (map-get? food-batches batch-id-2)
                batch2 (begin
                    (asserts! (is-eq (get current-holder batch1) caller) ERR-NOT-AUTHORIZED)
                    (asserts! (is-eq (get current-holder batch2) caller) ERR-NOT-AUTHORIZED)
                    (asserts! (is-eq (get status batch1) STATUS-ACTIVE) ERR-INVALID-STATUS)
                    (asserts! (is-eq (get status batch2) STATUS-ACTIVE) ERR-INVALID-STATUS)
                    (asserts! (is-eq (get current-stage batch1) (get current-stage batch2)) ERR-INVALID-STAGE)
                    (asserts! (is-eq (get unit batch1) (get unit batch2)) ERR-INVALID-QUANTITY)
                    
                    (map-set food-batches batch-id-1
                        (merge batch1 {status: STATUS-COMPLETED, updated-at: stacks-block-height}))
                    (map-set food-batches batch-id-2
                        (merge batch2 {status: STATUS-COMPLETED, updated-at: stacks-block-height}))
                    
                    (map-set food-batches merged-batch-id {
                        product-name: merged-product-name,
                        producer: (get producer batch1),
                        current-holder: caller,
                        current-stage: (get current-stage batch1),
                        status: STATUS-ACTIVE,
                        quantity: (+ (get quantity batch1) (get quantity batch2)),
                        unit: (get unit batch1),
                        origin-location: (get origin-location batch1),
                        production-date: (if (< (get production-date batch1) (get production-date batch2))
                            (get production-date batch1) (get production-date batch2)),
                        expiry-date: (if (< (get expiry-date batch1) (get expiry-date batch2))
                            (get expiry-date batch1) (get expiry-date batch2)),
                        created-at: stacks-block-height,
                        updated-at: stacks-block-height
                    })
                    
                    (var-set total-batches-created (+ (var-get total-batches-created) u1))
                    (ok merged-batch-id))
                ERR-NOT-FOUND)
            ERR-NOT-FOUND
        )
    )
)

;; ========================================
;; VERIFICATION & COMPLIANCE
;; ========================================

(define-public (verify-checkpoint (batch-id uint) (checkpoint-id uint))
    (let ((caller tx-sender))
        (asserts! (is-participant-active caller) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (unwrap! (get-participant-role caller) ERR-NOT-AUTHORIZED) ROLE-INSPECTOR)
                  ERR-NOT-AUTHORIZED)
        
        (match (map-get? batch-checkpoints {batch-id: batch-id, checkpoint-id: checkpoint-id})
            checkpoint (begin
                (map-set batch-checkpoints {batch-id: batch-id, checkpoint-id: checkpoint-id}
                    (merge checkpoint {verified: true}))
                (update-participant-reputation (get handler checkpoint) 2)
                (ok true))
            ERR-NOT-FOUND
        )
    )
)

;; ========================================
;; ADMIN FUNCTIONS
;; ========================================

(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-fee u1000) ERR-INVALID-STATUS)
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)

(define-public (deactivate-participant (participant principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (match (map-get? participants participant)
            entry (begin
                (map-set participants participant (merge entry {is-active: false}))
                (ok true))
            ERR-NOT-FOUND
        )
    )
)

(define-public (emergency-batch-quarantine (batch-id uint) (reason (string-ascii 500)))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (match (map-get? food-batches batch-id)
            batch (begin
                (map-set food-batches batch-id
                    (merge batch {status: STATUS-CONTAMINATED, updated-at: stacks-block-height}))
                (map-set batch-recalls batch-id {
                    initiated-by: CONTRACT-OWNER,
                    reason: reason,
                    recall-date: stacks-block-height,
                    affected-parties: (list),
                    resolved: false
                })
                (ok true))
            ERR-NOT-FOUND
        )
    )
)

;; ========================================
;; READ-ONLY FUNCTIONS
;; ========================================

(define-read-only (get-batch-details (batch-id uint))
    (map-get? food-batches batch-id)
)

(define-read-only (get-participant-info (participant principal))
    (map-get? participants participant)
)

(define-read-only (get-checkpoint-details (batch-id uint) (checkpoint-id uint))
    (map-get? batch-checkpoints {batch-id: batch-id, checkpoint-id: checkpoint-id})
)

(define-read-only (get-certification (batch-id uint) (cert-type uint))
    (map-get? batch-certifications {batch-id: batch-id, cert-type: cert-type})
)

(define-read-only (get-inspection-report (batch-id uint) (report-id uint))
    (map-get? inspection-reports {batch-id: batch-id, report-id: report-id})
)

(define-read-only (get-batch-recall (batch-id uint))
    (map-get? batch-recalls batch-id)
)

(define-read-only (get-transfer-details (batch-id uint) (transfer-id uint))
    (map-get? batch-transfers {batch-id: batch-id, transfer-id: transfer-id})
)

(define-read-only (get-consumer-feedback (batch-id uint) (consumer principal))
    (map-get? consumer-feedback {batch-id: batch-id, consumer: consumer})
)

(define-read-only (get-certifier-credentials (certifier principal) (cert-type uint))
    (map-get? certifier-credentials {certifier: certifier, cert-type: cert-type})
)

(define-read-only (get-platform-stats)
    (ok {
        total-batches: (var-get total-batches-created),
        total-certifications: (var-get total-certifications-issued),
        platform-fee: (var-get platform-fee-percentage)
    })
)

(define-read-only (verify-batch-authenticity (batch-id uint))
    (match (map-get? food-batches batch-id)
        batch (ok {
            exists: true,
            status: (get status batch),
            current-stage: (get current-stage batch),
            producer: (get producer batch),
            is-active: (is-eq (get status batch) STATUS-ACTIVE)
        })
        (ok {
            exists: false,
            status: u0,
            current-stage: u0,
            producer: CONTRACT-OWNER,
            is-active: false
        })
    )
)

(define-read-only (get-batch-supply-chain-integrity (batch-id uint))
    (match (map-get? food-batches batch-id)
        batch (let (
            (has-organic (is-some (map-get? batch-certifications {batch-id: batch-id, cert-type: CERT-ORGANIC})))
            (has-haccp (is-some (map-get? batch-certifications {batch-id: batch-id, cert-type: CERT-HACCP})))
            (is-recalled (is-eq (get status batch) STATUS-RECALLED))
            (is-contaminated (is-eq (get status batch) STATUS-CONTAMINATED))
        )
            (ok {
                batch-id: batch-id,
                integrity-score: (if is-contaminated u0
                    (if is-recalled u30
                        (+ u60 (if has-organic u20 u0) (if has-haccp u20 u0)))),
                has-certifications: (or has-organic has-haccp),
                is-safe: (and (not is-recalled) (not is-contaminated)),
                current-stage: (get current-stage batch),
                days-since-production: (- stacks-block-height (get production-date batch))
            }))
        ERR-NOT-FOUND
    )
)

(define-read-only (calculate-participant-trust-score (participant principal))
    (match (map-get? participants participant)
        entry (let (
            (base-reputation (get reputation-score entry))
            (violation-penalty (* (get violations entry) u15))
            (completion-bonus (/ (* (get completed-batches entry) u5) u1))
            (stake-bonus (if (> (get stake-amount entry) u50000000) u10 u0))
        )
            (ok {
                trust-score: (if (> (+ base-reputation completion-bonus stake-bonus) violation-penalty)
                    (- (+ base-reputation completion-bonus stake-bonus) violation-penalty) u0),
                reputation: base-reputation,
                completed-batches: (get completed-batches entry),
                violations: (get violations entry),
                stake-amount: (get stake-amount entry)
            }))
        ERR-NOT-FOUND
    )
)

(define-read-only (is-certification-valid (batch-id uint) (cert-type uint))
    (match (map-get? batch-certifications {batch-id: batch-id, cert-type: cert-type})
        cert (ok {
            is-valid: (and (get is-valid cert) (> (get expires-at cert) stacks-block-height)),
            certifier: (get certifier cert),
            issued-at: (get issued-at cert),
            expires-at: (get expires-at cert),
            blocks-until-expiry: (if (> (get expires-at cert) stacks-block-height)
                (- (get expires-at cert) stacks-block-height) u0)
        })
        ERR-NOT-FOUND
    )
)

(define-read-only (get-batch-temperature-compliance (batch-id uint) (checkpoint-id uint))
    (match (map-get? batch-checkpoints {batch-id: batch-id, checkpoint-id: checkpoint-id})
        checkpoint (match (map-get? food-batches batch-id)
            batch (let (
                (temp (get temperature checkpoint))
                (stage (get stage checkpoint))
                (is-compliant (is-valid-temperature temp stage))
            )
                (ok {
                    temperature: temp,
                    stage: stage,
                    is-compliant: is-compliant,
                    timestamp: (get timestamp checkpoint),
                    handler: (get handler checkpoint)
                }))
            ERR-NOT-FOUND)
        ERR-NOT-FOUND
    )
)

(define-read-only (check-batch-certifications-status (batch-id uint))
    (let (
        (organic (map-get? batch-certifications {batch-id: batch-id, cert-type: CERT-ORGANIC}))
        (non-gmo (map-get? batch-certifications {batch-id: batch-id, cert-type: CERT-NON-GMO}))
        (fair-trade (map-get? batch-certifications {batch-id: batch-id, cert-type: CERT-FAIR-TRADE}))
        (haccp (map-get? batch-certifications {batch-id: batch-id, cert-type: CERT-HACCP}))
    )
        (ok {
            has-organic: (is-some organic),
            has-non-gmo: (is-some non-gmo),
            has-fair-trade: (is-some fair-trade),
            has-haccp: (is-some haccp),
            certification-count: (+ 
                (if (is-some organic) u1 u0)
                (if (is-some non-gmo) u1 u0)
                (if (is-some fair-trade) u1 u0)
                (if (is-some haccp) u1 u0))
        })
    )
)

(define-read-only (get-batch-journey-summary (batch-id uint))
    (match (map-get? food-batches batch-id)
        batch (ok {
            batch-id: batch-id,
            product: (get product-name batch),
            origin: (get origin-location batch),
            producer: (get producer batch),
            current-holder: (get current-holder batch),
            current-stage: (get current-stage batch),
            status: (get status batch),
            age-in-blocks: (- stacks-block-height (get production-date batch)),
            blocks-until-expiry: (if (> (get expiry-date batch) stacks-block-height)
                (- (get expiry-date batch) stacks-block-height) u0),
            is-expired: (>= stacks-block-height (get expiry-date batch))
        })
        ERR-NOT-FOUND
    )
)

(define-read-only (get-participant-performance (participant principal))
    (match (map-get? participants participant)
        entry (ok {
            participant: participant,
            role: (get role entry),
            reputation-score: (get reputation-score entry),
            active-batches: (get active-batches entry),
            completed-batches: (get completed-batches entry),
            violations: (get violations entry),
            stake-amount: (get stake-amount entry),
            completion-rate: (if (> (+ (get active-batches entry) (get completed-batches entry)) u0)
                (/ (* (get completed-batches entry) u100) 
                   (+ (get active-batches entry) (get completed-batches entry))) u0),
            is-active: (get is-active entry)
        })
        ERR-NOT-FOUND
    )
)

(define-read-only (get-complete-batch-info (batch-id uint))
    (match (map-get? food-batches batch-id)
        batch (ok {
            batch-details: batch,
            age: (- stacks-block-height (get production-date batch)),
            is-expired: (>= stacks-block-height (get expiry-date batch)),
            blocks-until-expiry: (if (> (get expiry-date batch) stacks-block-height)
                (- (get expiry-date batch) stacks-block-height) u0),
            has-recall: (is-some (map-get? batch-recalls batch-id))
        })
        ERR-NOT-FOUND
    )
)

(define-read-only (is-batch-expired (batch-id uint))
    (match (map-get? food-batches batch-id)
        batch (ok (>= stacks-block-height (get expiry-date batch)))
        ERR-NOT-FOUND
    )
)

(define-read-only (get-batch-age (batch-id uint))
    (match (map-get? food-batches batch-id)
        batch (ok (- stacks-block-height (get production-date batch)))
        ERR-NOT-FOUND
    )
)

(define-read-only (can-transfer-batch (batch-id uint) (participant principal))
    (match (map-get? food-batches batch-id)
        batch (ok {
            is-holder: (is-eq (get current-holder batch) participant),
            is-active: (is-eq (get status batch) STATUS-ACTIVE),
            can-transfer: (and 
                (is-eq (get current-holder batch) participant)
                (is-eq (get status batch) STATUS-ACTIVE))
        })
        ERR-NOT-FOUND
    )
)

(define-read-only (is-participant-registered (participant principal))
    (is-some (map-get? participants participant))
)

(define-read-only (get-participant-active-batch-count (participant principal))
    (match (map-get? participants participant)
        entry (ok (get active-batches entry))
        ERR-NOT-FOUND
    )
)

(define-read-only (get-participant-reputation (participant principal))
    (match (map-get? participants participant)
        entry (ok (get reputation-score entry))
        ERR-NOT-FOUND
    )
)

(define-read-only (has-valid-certification (batch-id uint) (cert-type uint))
    (match (map-get? batch-certifications {batch-id: batch-id, cert-type: cert-type})
        cert (ok (and (get is-valid cert) (> (get expires-at cert) stacks-block-height)))
        (ok false)
    )
)

(define-read-only (is-batch-in-supply-chain (batch-id uint))
    (match (map-get? food-batches batch-id)
        batch (ok (and 
            (is-eq (get status batch) STATUS-ACTIVE)
            (< (get current-stage batch) STAGE-COMPLETED)))
        (ok false)
    )
)

(define-read-only (validate-batch-transfer-stage (current-stage uint) (new-stage uint))
    (ok (and (> new-stage current-stage) (<= new-stage STAGE-COMPLETED)))
)

(define-read-only (get-required-stake-for-role (role uint))
    (ok (if (is-eq role ROLE-FARMER) STAKE-FARMER
        (if (is-eq role ROLE-PROCESSOR) STAKE-PROCESSOR
            (if (is-eq role ROLE-DISTRIBUTOR) STAKE-DISTRIBUTOR
                (if (is-eq role ROLE-RETAILER) STAKE-RETAILER
                    (if (is-eq role ROLE-CERTIFIER) STAKE-CERTIFIER u0))))))
)

(define-read-only (get-contract-stats)
    (ok {
        total-batches: (var-get total-batches-created),
        total-certifications: (var-get total-certifications-issued),
        platform-fee: (var-get platform-fee-percentage),
        batch-nonce: (var-get batch-nonce),
        checkpoint-nonce: (var-get checkpoint-nonce)
    })
)

(define-read-only (is-batch-from-producer (batch-id uint) (producer principal))
    (match (map-get? food-batches batch-id)
        batch (ok (is-eq (get producer batch) producer))
        ERR-NOT-FOUND
    )
)

(define-read-only (is-batch-held-by (batch-id uint) (holder principal))
    (match (map-get? food-batches batch-id)
        batch (ok (is-eq (get current-holder batch) holder))
        ERR-NOT-FOUND
    )
)

(define-read-only (is-batch-at-stage (batch-id uint) (stage uint))
    (match (map-get? food-batches batch-id)
        batch (ok (is-eq (get current-stage batch) stage))
        ERR-NOT-FOUND
    )
)