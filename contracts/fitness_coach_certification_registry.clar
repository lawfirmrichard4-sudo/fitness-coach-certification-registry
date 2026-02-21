;; title: fitness_coach_certification_registry
;; version: 1.0.0
;; summary: Smart contract for Fitness Coach Certification Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-CERT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-EXPIRED u410)

(define-constant CONTRACT-OWNER tx-sender)
(define-constant CERT-VALIDITY-BLOCKS u157680)

(define-map coaches
  { coach-id: principal }
  {
    name: (string-ascii 100),
    email: (string-ascii 100),
    specialty: (string-ascii 50),
    created-at: uint
  }
)

(define-map certifications
  { cert-id: uint }
  {
    coach-id: principal,
    cert-name: (string-ascii 100),
    issued-at: uint,
    expires-at: uint,
    verified: bool
  }
)

(define-map cert-counter
  { key: (string-ascii 5) }
  { count: uint }
)

(define-data-var total-coaches uint u0)
(define-data-var total-certs uint u0)

(define-public (register-coach (name (string-ascii 100)) (email (string-ascii 100)) (specialty (string-ascii 50)))
  (let
    (
      (coach-exists (map-get? coaches { coach-id: tx-sender }))
    )
    (if (is-some coach-exists)
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set coaches
          { coach-id: tx-sender }
          {
            name: name,
            email: email,
            specialty: specialty,
            created-at: burn-block-height
          }
        )
        (var-set total-coaches (+ (var-get total-coaches) u1))
        (ok tx-sender)
      )
    )
  )
)

(define-public (issue-certification (coach-id principal) (cert-name (string-ascii 100)) (validity-blocks uint))
  (let
    (
      (coach-exists (map-get? coaches { coach-id: coach-id }))
      (new-cert-id (+ (var-get total-certs) u1))
      (expiry (+ burn-block-height validity-blocks))
    )
    (if (is-none coach-exists)
      (err ERR-NOT-FOUND)
      (begin
        (map-set certifications
          { cert-id: new-cert-id }
          {
            coach-id: coach-id,
            cert-name: cert-name,
            issued-at: burn-block-height,
            expires-at: expiry,
            verified: true
          }
        )
        (var-set total-certs new-cert-id)
        (ok new-cert-id)
      )
    )
  )
)

(define-public (revoke-certification (cert-id uint))
  (let
    (
      (cert (map-get? certifications { cert-id: cert-id }))
    )
    (if (is-none cert)
      (err ERR-NOT-FOUND)
      (begin
        (map-set certifications
          { cert-id: cert-id }
          (merge (unwrap! cert (err ERR-NOT-FOUND)) { verified: false })
        )
        (ok true)
      )
    )
  )
)

(define-read-only (get-coach-profile (coach-id principal))
  (map-get? coaches { coach-id: coach-id })
)

(define-read-only (get-certification (cert-id uint))
  (let
    (
      (cert (map-get? certifications { cert-id: cert-id }))
    )
    (match cert
      cert-data
      (if (>= burn-block-height (get expires-at cert-data))
        (ok (merge cert-data { verified: false }))
        (ok cert-data)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (is-certification-valid (cert-id uint))
  (let
    (
      (cert (map-get? certifications { cert-id: cert-id }))
    )
    (match cert
      cert-data
      (ok (and (get verified cert-data) (< burn-block-height (get expires-at cert-data))))
      (ok false)
    )
  )
)
