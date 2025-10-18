;; Equipment Location Tracker Smart Contract
;; Tracks construction equipment locations, movements, and security status
;; Provides theft prevention and real-time monitoring capabilities

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-EQUIPMENT-EXISTS (err u101))
(define-constant ERR-EQUIPMENT-NOT-FOUND (err u102))
(define-constant ERR-INVALID-LOCATION (err u103))
(define-constant ERR-INVALID-PARAMETERS (err u104))
(define-constant ERR-ACCESS-DENIED (err u105))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-EQUIPMENT-COUNT u10000)
(define-constant MAX-LOCATION-HISTORY u100)

;; Data variables
(define-data-var next-equipment-id uint u1)
(define-data-var total-equipment-count uint u0)
(define-data-var total-alerts uint u0)
(define-data-var total-locations-recorded uint u0)

;; Equipment registration data
(define-map equipment-registry
  { equipment-id: (string-ascii 50) }
  {
    owner: principal,
    equipment-type: (string-ascii 50),
    model: (string-ascii 100),
    serial-number: (string-ascii 100),
    registration-date: uint,
    status: (string-ascii 20),
    current-location: (string-ascii 100),
    last-update: uint,
    authorized-operators: (list 10 principal),
    security-level: uint
  }
)

;; Location tracking data
(define-map location-history
  { equipment-id: (string-ascii 50), timestamp: uint }
  {
    coordinates: (string-ascii 100),
    address: (string-ascii 200),
    operator: principal,
    movement-type: (string-ascii 30),
    speed: uint,
    status: (string-ascii 20)
  }
)

;; Security alerts
(define-map security-alerts
  { alert-id: uint }
  {
    equipment-id: (string-ascii 50),
    alert-type: (string-ascii 50),
    timestamp: uint,
    location: (string-ascii 100),
    severity: uint,
    status: (string-ascii 20),
    description: (string-ascii 500)
  }
)

;; Equipment authorization
(define-map equipment-authorization
  { equipment-id: (string-ascii 50), operator: principal }
  {
    access-level: uint,
    granted-by: principal,
    granted-date: uint,
    expiry-date: uint,
    permissions: (list 10 (string-ascii 30))
  }
)

;; Geofence definitions
(define-map geofences
  { fence-id: uint }
  {
    name: (string-ascii 100),
    coordinates: (string-ascii 500),
    radius: uint,
    equipment-ids: (list 50 (string-ascii 50)),
    alert-on-exit: bool,
    alert-on-entry: bool,
    created-by: principal,
    created-date: uint
  }
)

;; Private functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-equipment-owner (equipment-id (string-ascii 50)))
  (match (map-get? equipment-registry { equipment-id: equipment-id })
    equipment (is-eq tx-sender (get owner equipment))
    false
  )
)

(define-private (is-authorized-operator (equipment-id (string-ascii 50)))
  (match (map-get? equipment-registry { equipment-id: equipment-id })
    equipment (
      or
      (is-eq tx-sender (get owner equipment))
      (is-some (index-of (get authorized-operators equipment) tx-sender))
    )
    false
  )
)

(define-private (validate-coordinates (coordinates (string-ascii 100)))
  (and
    (> (len coordinates) u0)
    (<= (len coordinates) u100)
  )
)

(define-private (increment-equipment-count)
  (var-set total-equipment-count (+ (var-get total-equipment-count) u1))
)

(define-private (increment-alert-count)
  (var-set total-alerts (+ (var-get total-alerts) u1))
)

(define-private (increment-location-count)
  (var-set total-locations-recorded (+ (var-get total-locations-recorded) u1))
)

;; Public functions

;; Register new equipment
(define-public (register-equipment 
  (equipment-id (string-ascii 50))
  (equipment-type (string-ascii 50))
  (model (string-ascii 100))
  (serial-number (string-ascii 100))
  (initial-location (string-ascii 100))
  (security-level uint)
  )
  (begin
    (asserts! (> (len equipment-id) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> (len equipment-type) u0) ERR-INVALID-PARAMETERS)
    (asserts! (validate-coordinates initial-location) ERR-INVALID-LOCATION)
    (asserts! (is-none (map-get? equipment-registry { equipment-id: equipment-id })) ERR-EQUIPMENT-EXISTS)
    (asserts! (< (var-get total-equipment-count) MAX-EQUIPMENT-COUNT) ERR-INVALID-PARAMETERS)
    
    (map-set equipment-registry
      { equipment-id: equipment-id }
      {
        owner: tx-sender,
        equipment-type: equipment-type,
        model: model,
        serial-number: serial-number,
        registration-date: block-height,
        status: "active",
        current-location: initial-location,
        last-update: block-height,
        authorized-operators: (list tx-sender),
        security-level: security-level
      }
    )
    
    (increment-equipment-count)
    (ok equipment-id)
  )
)

;; Update equipment location
(define-public (update-location
  (equipment-id (string-ascii 50))
  (coordinates (string-ascii 100))
  (address (string-ascii 200))
  (movement-type (string-ascii 30))
  (speed uint)
  )
  (begin
    (asserts! (is-authorized-operator equipment-id) ERR-NOT-AUTHORIZED)
    (asserts! (validate-coordinates coordinates) ERR-INVALID-LOCATION)
    (asserts! (is-some (map-get? equipment-registry { equipment-id: equipment-id })) ERR-EQUIPMENT-NOT-FOUND)
    
    ;; Record location in history
    (map-set location-history
      { equipment-id: equipment-id, timestamp: block-height }
      {
        coordinates: coordinates,
        address: address,
        operator: tx-sender,
        movement-type: movement-type,
        speed: speed,
        status: "recorded"
      }
    )
    
    ;; Update current location in equipment registry
    (match (map-get? equipment-registry { equipment-id: equipment-id })
      equipment (begin
        (map-set equipment-registry
          { equipment-id: equipment-id }
          (merge equipment { 
            current-location: coordinates,
            last-update: block-height
          })
        )
        true
      )
      false
    )
    
    (increment-location-count)
    (ok true)
  )
)

;; Create security alert
(define-public (create-security-alert
  (equipment-id (string-ascii 50))
  (alert-type (string-ascii 50))
  (location (string-ascii 100))
  (severity uint)
  (description (string-ascii 500))
  )
  (begin
    (asserts! (is-authorized-operator equipment-id) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? equipment-registry { equipment-id: equipment-id })) ERR-EQUIPMENT-NOT-FOUND)
    (asserts! (<= severity u5) ERR-INVALID-PARAMETERS)
    
    (let ((alert-id (var-get total-alerts)))
      (map-set security-alerts
        { alert-id: alert-id }
        {
          equipment-id: equipment-id,
          alert-type: alert-type,
          timestamp: block-height,
          location: location,
          severity: severity,
          status: "active",
          description: description
        }
      )
      
      (increment-alert-count)
      (ok alert-id)
    )
  )
)

;; Grant equipment access to operator
(define-public (grant-access
  (equipment-id (string-ascii 50))
  (operator principal)
  (access-level uint)
  (expiry-date uint)
  (permissions (list 10 (string-ascii 30)))
  )
  (begin
    (asserts! (is-equipment-owner equipment-id) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? equipment-registry { equipment-id: equipment-id })) ERR-EQUIPMENT-NOT-FOUND)
    
    (map-set equipment-authorization
      { equipment-id: equipment-id, operator: operator }
      {
        access-level: access-level,
        granted-by: tx-sender,
        granted-date: block-height,
        expiry-date: expiry-date,
        permissions: permissions
      }
    )
    
    ;; Add operator to authorized list
    (match (map-get? equipment-registry { equipment-id: equipment-id })
      equipment (
        let ((current-operators (get authorized-operators equipment)))
        (begin
          (if (is-none (index-of current-operators operator))
            (map-set equipment-registry
              { equipment-id: equipment-id }
              (merge equipment {
                authorized-operators: (unwrap-panic (as-max-len? (append current-operators operator) u10))
              })
            )
            true
          )
          true
        )
      )
      false
    )
    
    (ok true)
  )
)

;; Update equipment status
(define-public (update-equipment-status
  (equipment-id (string-ascii 50))
  (new-status (string-ascii 20))
  )
  (begin
    (asserts! (is-authorized-operator equipment-id) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? equipment-registry { equipment-id: equipment-id })) ERR-EQUIPMENT-NOT-FOUND)
    
    (match (map-get? equipment-registry { equipment-id: equipment-id })
      equipment (begin
        (map-set equipment-registry
          { equipment-id: equipment-id }
          (merge equipment { status: new-status })
        )
        true
      )
      false
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get equipment details
(define-read-only (get-equipment (equipment-id (string-ascii 50)))
  (map-get? equipment-registry { equipment-id: equipment-id })
)

;; Get location history
(define-read-only (get-location-history (equipment-id (string-ascii 50)) (timestamp uint))
  (map-get? location-history { equipment-id: equipment-id, timestamp: timestamp })
)

;; Get security alert
(define-read-only (get-security-alert (alert-id uint))
  (map-get? security-alerts { alert-id: alert-id })
)

;; Get equipment authorization
(define-read-only (get-authorization (equipment-id (string-ascii 50)) (operator principal))
  (map-get? equipment-authorization { equipment-id: equipment-id, operator: operator })
)

;; Get system statistics
(define-read-only (get-system-stats)
  {
    total-equipment: (var-get total-equipment-count),
    total-alerts: (var-get total-alerts),
    total-locations: (var-get total-locations-recorded),
    contract-owner: CONTRACT-OWNER
  }
)
