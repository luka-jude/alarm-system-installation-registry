;; title: alarm_system_installation_registry
;; version: 1.0.0
;; summary: Smart contract for Alarm System Installation Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var total-installations uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map installations
  { installation-id: uint }
  {
    client-address: principal,
    property-address: (string-ascii 100),
    installer-address: principal,
    installation-date: uint,
    system-type: (string-ascii 50),
    warranty-months: uint,
    status: (string-ascii 20),
    last-updated: uint
  }
)

(define-map installer-registry
  { installer-address: principal }
  {
    company-name: (string-ascii 100),
    registration-date: uint,
    total-installations: uint,
    is-active: bool
  }
)

(define-map client-installations
  { client: principal }
  { installation-ids: (list 100 uint) }
)

(define-public (register-installer (company-name (string-ascii 100)) (installer-address principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (is-none (map-get? installer-registry { installer-address: installer-address })) (err ERR-ALREADY-EXISTS))
    (map-set installer-registry
      { installer-address: installer-address }
      {
        company-name: company-name,
        registration-date: burn-block-height,
        total-installations: u0,
        is-active: true
      }
    )
    (ok true)
  )
)

(define-public (create-installation (client-address principal) (property-address (string-ascii 100)) (installer-address principal) (system-type (string-ascii 50)) (warranty-months uint))
  (let
    (
      (installation-id (+ (var-get total-installations) u1))
      (installer-info (unwrap! (map-get? installer-registry { installer-address: installer-address }) (err ERR-NOT-FOUND)))
    )
    (begin
      (asserts! (get is-active installer-info) (err ERR-UNAUTHORIZED))
      (map-set installations
        { installation-id: installation-id }
        {
          client-address: client-address,
          property-address: property-address,
          installer-address: installer-address,
          installation-date: burn-block-height,
          system-type: system-type,
          warranty-months: warranty-months,
          status: "active",
          last-updated: burn-block-height
        }
      )
      (var-set total-installations installation-id)
      (ok installation-id)
    )
  )
)

(define-public (update-installation-status (installation-id uint) (new-status (string-ascii 20)))
  (let
    (
      (installation (unwrap! (map-get? installations { installation-id: installation-id }) (err ERR-NOT-FOUND)))
    )
    (begin
      (asserts! (is-eq tx-sender (get installer-address installation)) (err ERR-UNAUTHORIZED))
      (map-set installations
        { installation-id: installation-id }
        (merge installation { status: new-status, last-updated: burn-block-height })
      )
      (ok true)
    )
  )
)

(define-public (deactivate-installer (installer-address principal))
  (let
    (
      (installer (unwrap! (map-get? installer-registry { installer-address: installer-address }) (err ERR-NOT-FOUND)))
    )
    (begin
      (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
      (map-set installer-registry
        { installer-address: installer-address }
        (merge installer { is-active: false })
      )
      (ok true)
    )
  )
)

(define-read-only (get-installation (installation-id uint))
  (map-get? installations { installation-id: installation-id })
)

(define-read-only (get-installer-info (installer-address principal))
  (map-get? installer-registry { installer-address: installer-address })
)

(define-read-only (get-total-installations)
  (ok (var-get total-installations))
)
