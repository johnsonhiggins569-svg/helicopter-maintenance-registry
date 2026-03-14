;; title: helicopter_maintenance_registry
;; version: 1.0.0
;; summary: Smart contract for Helicopter Maintenance Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-map helicopters
  { helicopter-id: uint }
  { owner: principal, model: (string-ascii 50), registration: (string-ascii 20), created-at: uint }
)

(define-map maintenance-records
  { record-id: uint }
  { helicopter-id: uint, maintenance-type: (string-ascii 30), technician: principal, completion-date: uint, hours-worked: uint, cost: uint }
)

(define-map maintenance-schedule
  { helicopter-id: uint }
  { next-service: uint, service-interval: uint, last-service: uint }
)

(define-data-var next-helicopter-id uint u1)
(define-data-var next-record-id uint u1)
(define-data-var total-maintenance-cost uint u0)

(define-public (register-helicopter (model (string-ascii 50)) (registration (string-ascii 20)))
  (let ((heli-id (var-get next-helicopter-id)))
    (map-set helicopters
      { helicopter-id: heli-id }
      { owner: tx-sender, model: model, registration: registration, created-at: burn-block-height }
    )
    (map-set maintenance-schedule
      { helicopter-id: heli-id }
      { next-service: (+ burn-block-height u52560), service-interval: u52560, last-service: burn-block-height }
    )
    (var-set next-helicopter-id (+ heli-id u1))
    (ok heli-id)
  )
)

(define-public (record-maintenance (helicopter-id uint) (maintenance-type (string-ascii 30)) (hours-worked uint) (cost uint))
  (let ((heli (map-get? helicopters { helicopter-id: helicopter-id })))
    (if (is-none heli)
      (err ERR-NOT-FOUND)
      (let ((heli-data (unwrap! heli (err ERR-NOT-FOUND))))
        (if (not (is-eq (get owner heli-data) tx-sender))
          (err ERR-UNAUTHORIZED)
          (let ((record-id (var-get next-record-id)))
            (map-set maintenance-records
              { record-id: record-id }
              { helicopter-id: helicopter-id, maintenance-type: maintenance-type, technician: tx-sender, completion-date: burn-block-height, hours-worked: hours-worked, cost: cost }
            )
            (var-set total-maintenance-cost (+ (var-get total-maintenance-cost) cost))
            (var-set next-record-id (+ record-id u1))
            (ok record-id)
          )
        )
      )
    )
  )
)

(define-public (update-service-schedule (helicopter-id uint) (next-service uint) (service-interval uint))
  (let ((heli (map-get? helicopters { helicopter-id: helicopter-id })))
    (if (is-none heli)
      (err ERR-NOT-FOUND)
      (let ((heli-data (unwrap! heli (err ERR-NOT-FOUND))))
        (if (not (is-eq (get owner heli-data) tx-sender))
          (err ERR-UNAUTHORIZED)
          (begin
            (map-set maintenance-schedule
              { helicopter-id: helicopter-id }
              { next-service: next-service, service-interval: service-interval, last-service: burn-block-height }
            )
            (ok true)
          )
        )
      )
    )
  )
)

(define-read-only (get-helicopter-info (helicopter-id uint))
  (map-get? helicopters { helicopter-id: helicopter-id })
)

(define-read-only (get-maintenance-record (record-id uint))
  (map-get? maintenance-records { record-id: record-id })
)

(define-read-only (get-service-schedule (helicopter-id uint))
  (map-get? maintenance-schedule { helicopter-id: helicopter-id })
)

(define-read-only (get-total-maintenance-cost)
  (ok (var-get total-maintenance-cost))
)
