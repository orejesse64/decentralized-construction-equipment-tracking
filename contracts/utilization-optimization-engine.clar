;; Utilization Optimization Engine Smart Contract
;; Optimizes construction equipment utilization and scheduling
;; Provides analytics and resource allocation optimization

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-EQUIPMENT-NOT-FOUND (err u201))
(define-constant ERR-INVALID-SCHEDULE (err u202))
(define-constant ERR-SCHEDULE-CONFLICT (err u203))
(define-constant ERR-INVALID-PARAMETERS (err u204))
(define-constant ERR-ACCESS-DENIED (err u205))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-SCHEDULE-ENTRIES u1000)
(define-constant OPTIMAL-UTILIZATION-THRESHOLD u80)
(define-constant MIN-MAINTENANCE-INTERVAL u168) ;; hours

;; Data variables
(define-data-var total-schedules uint u0)
(define-data-var total-usage-records uint u0)
(define-data-var total-maintenance-events uint u0)
(define-data-var system-efficiency-score uint u0)

;; Equipment scheduling data
(define-map equipment-schedules
  { schedule-id: uint }
  {
    equipment-id: (string-ascii 50),
    project-id: (string-ascii 50),
    start-time: uint,
    end-time: uint,
    task-type: (string-ascii 100),
    operator: principal,
    location: (string-ascii 100),
    status: (string-ascii 20),
    priority: uint,
    estimated-hours: uint
  }
)

;; Equipment utilization metrics
(define-map utilization-metrics
  { equipment-id: (string-ascii 50), period: uint }
  {
    total-hours-scheduled: uint,
    total-hours-used: uint,
    idle-hours: uint,
    maintenance-hours: uint,
    utilization-rate: uint,
    efficiency-score: uint,
    revenue-generated: uint,
    operating-costs: uint
  }
)

;; Usage tracking records
(define-map usage-records
  { record-id: uint }
  {
    equipment-id: (string-ascii 50),
    start-time: uint,
    end-time: uint,
    task-performed: (string-ascii 100),
    operator: principal,
    fuel-consumed: uint,
    material-processed: uint,
    productivity-score: uint,
    downtime-minutes: uint,
    notes: (string-ascii 300)
  }
)

;; Maintenance scheduling
(define-map maintenance-schedule
  { maintenance-id: uint }
  {
    equipment-id: (string-ascii 50),
    maintenance-type: (string-ascii 50),
    scheduled-date: uint,
    estimated-duration: uint,
    priority: uint,
    status: (string-ascii 20),
    cost-estimate: uint,
    performed-by: (string-ascii 100),
    completion-date: uint
  }
)

;; Resource sharing network
(define-map sharing-network
  { equipment-id: (string-ascii 50) }
  {
    owner: principal,
    available-for-sharing: bool,
    hourly-rate: uint,
    minimum-duration: uint,
    maximum-distance: uint,
    sharing-conditions: (string-ascii 200),
    total-shared-hours: uint,
    sharing-revenue: uint,
    rating: uint
  }
)

;; Project resource allocation
(define-map project-allocations
  { project-id: (string-ascii 50) }
  {
    project-manager: principal,
    start-date: uint,
    end-date: uint,
    allocated-equipment: (list 20 (string-ascii 50)),
    budget: uint,
    resource-efficiency: uint,
    completion-status: uint,
    cost-variance: uint
  }
)

;; Private functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-equipment-authorized (equipment-id (string-ascii 50)))
  ;; This would typically check with the location tracker contract
  ;; For now, we'll use a simple authorization check
  (> (len equipment-id) u0)
)

(define-private (calculate-utilization-rate (scheduled-hours uint) (actual-hours uint))
  (if (> scheduled-hours u0)
    (/ (* actual-hours u100) scheduled-hours)
    u0
  )
)

(define-private (calculate-efficiency-score (utilization-rate uint) (productivity-score uint))
  (/ (+ utilization-rate productivity-score) u2)
)

(define-private (validate-schedule-time (start-time uint) (end-time uint))
  (and
    (> end-time start-time)
    (> start-time block-height)
    (< (- end-time start-time) u8760) ;; max 1 year
  )
)

(define-private (increment-schedules)
  (var-set total-schedules (+ (var-get total-schedules) u1))
)

(define-private (increment-usage-records)
  (var-set total-usage-records (+ (var-get total-usage-records) u1))
)

(define-private (increment-maintenance-events)
  (var-set total-maintenance-events (+ (var-get total-maintenance-events) u1))
)

;; Public functions

;; Create equipment schedule
(define-public (create-schedule
  (equipment-id (string-ascii 50))
  (project-id (string-ascii 50))
  (start-time uint)
  (end-time uint)
  (task-type (string-ascii 100))
  (location (string-ascii 100))
  (priority uint)
  (estimated-hours uint)
  )
  (begin
    (asserts! (is-equipment-authorized equipment-id) ERR-NOT-AUTHORIZED)
    (asserts! (validate-schedule-time start-time end-time) ERR-INVALID-SCHEDULE)
    (asserts! (<= priority u5) ERR-INVALID-PARAMETERS)
    (asserts! (< (var-get total-schedules) MAX-SCHEDULE-ENTRIES) ERR-INVALID-PARAMETERS)
    
    (let ((schedule-id (var-get total-schedules)))
      (map-set equipment-schedules
        { schedule-id: schedule-id }
        {
          equipment-id: equipment-id,
          project-id: project-id,
          start-time: start-time,
          end-time: end-time,
          task-type: task-type,
          operator: tx-sender,
          location: location,
          status: "scheduled",
          priority: priority,
          estimated-hours: estimated-hours
        }
      )
      
      (increment-schedules)
      (ok schedule-id)
    )
  )
)

;; Record equipment usage
(define-public (record-usage
  (equipment-id (string-ascii 50))
  (start-time uint)
  (end-time uint)
  (task-performed (string-ascii 100))
  (fuel-consumed uint)
  (material-processed uint)
  (productivity-score uint)
  (downtime-minutes uint)
  )
  (begin
    (asserts! (is-equipment-authorized equipment-id) ERR-NOT-AUTHORIZED)
    (asserts! (> end-time start-time) ERR-INVALID-PARAMETERS)
    (asserts! (<= productivity-score u100) ERR-INVALID-PARAMETERS)
    
    (let ((record-id (var-get total-usage-records)))
      (map-set usage-records
        { record-id: record-id }
        {
          equipment-id: equipment-id,
          start-time: start-time,
          end-time: end-time,
          task-performed: task-performed,
          operator: tx-sender,
          fuel-consumed: fuel-consumed,
          material-processed: material-processed,
          productivity-score: productivity-score,
          downtime-minutes: downtime-minutes,
          notes: ""
        }
      )
      
      (increment-usage-records)
      (ok record-id)
    )
  )
)

;; Update utilization metrics
(define-public (update-utilization-metrics
  (equipment-id (string-ascii 50))
  (period uint)
  (scheduled-hours uint)
  (actual-hours uint)
  (maintenance-hours uint)
  (revenue uint)
  (costs uint)
  )
  (begin
    (asserts! (is-equipment-authorized equipment-id) ERR-NOT-AUTHORIZED)
    (asserts! (>= scheduled-hours actual-hours) ERR-INVALID-PARAMETERS)
    
    (let 
      (
        (idle-hours (- scheduled-hours actual-hours maintenance-hours))
        (utilization-rate (calculate-utilization-rate scheduled-hours actual-hours))
        (efficiency-score (calculate-efficiency-score utilization-rate u85))
      )
      
      (map-set utilization-metrics
        { equipment-id: equipment-id, period: period }
        {
          total-hours-scheduled: scheduled-hours,
          total-hours-used: actual-hours,
          idle-hours: idle-hours,
          maintenance-hours: maintenance-hours,
          utilization-rate: utilization-rate,
          efficiency-score: efficiency-score,
          revenue-generated: revenue,
          operating-costs: costs
        }
      )
      
      (ok utilization-rate)
    )
  )
)

;; Schedule maintenance
(define-public (schedule-maintenance
  (equipment-id (string-ascii 50))
  (maintenance-type (string-ascii 50))
  (scheduled-date uint)
  (estimated-duration uint)
  (priority uint)
  (cost-estimate uint)
  )
  (begin
    (asserts! (is-equipment-authorized equipment-id) ERR-NOT-AUTHORIZED)
    (asserts! (> scheduled-date block-height) ERR-INVALID-PARAMETERS)
    (asserts! (<= priority u5) ERR-INVALID-PARAMETERS)
    
    (let ((maintenance-id (var-get total-maintenance-events)))
      (map-set maintenance-schedule
        { maintenance-id: maintenance-id }
        {
          equipment-id: equipment-id,
          maintenance-type: maintenance-type,
          scheduled-date: scheduled-date,
          estimated-duration: estimated-duration,
          priority: priority,
          status: "scheduled",
          cost-estimate: cost-estimate,
          performed-by: "",
          completion-date: u0
        }
      )
      
      (increment-maintenance-events)
      (ok maintenance-id)
    )
  )
)

;; Register for sharing network
(define-public (register-for-sharing
  (equipment-id (string-ascii 50))
  (hourly-rate uint)
  (minimum-duration uint)
  (maximum-distance uint)
  (sharing-conditions (string-ascii 200))
  )
  (begin
    (asserts! (is-equipment-authorized equipment-id) ERR-NOT-AUTHORIZED)
    (asserts! (> hourly-rate u0) ERR-INVALID-PARAMETERS)
    
    (map-set sharing-network
      { equipment-id: equipment-id }
      {
        owner: tx-sender,
        available-for-sharing: true,
        hourly-rate: hourly-rate,
        minimum-duration: minimum-duration,
        maximum-distance: maximum-distance,
        sharing-conditions: sharing-conditions,
        total-shared-hours: u0,
        sharing-revenue: u0,
        rating: u5
      }
    )
    
    (ok true)
  )
)

;; Create project allocation
(define-public (create-project-allocation
  (project-id (string-ascii 50))
  (start-date uint)
  (end-date uint)
  (equipment-list (list 20 (string-ascii 50)))
  (budget uint)
  )
  (begin
    (asserts! (> (len project-id) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> end-date start-date) ERR-INVALID-PARAMETERS)
    (asserts! (> budget u0) ERR-INVALID-PARAMETERS)
    
    (map-set project-allocations
      { project-id: project-id }
      {
        project-manager: tx-sender,
        start-date: start-date,
        end-date: end-date,
        allocated-equipment: equipment-list,
        budget: budget,
        resource-efficiency: u0,
        completion-status: u0,
        cost-variance: u0
      }
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get equipment schedule
(define-read-only (get-schedule (schedule-id uint))
  (map-get? equipment-schedules { schedule-id: schedule-id })
)

;; Get utilization metrics
(define-read-only (get-utilization-metrics (equipment-id (string-ascii 50)) (period uint))
  (map-get? utilization-metrics { equipment-id: equipment-id, period: period })
)

;; Get usage record
(define-read-only (get-usage-record (record-id uint))
  (map-get? usage-records { record-id: record-id })
)

;; Get maintenance schedule
(define-read-only (get-maintenance-schedule (maintenance-id uint))
  (map-get? maintenance-schedule { maintenance-id: maintenance-id })
)

;; Get sharing network entry
(define-read-only (get-sharing-info (equipment-id (string-ascii 50)))
  (map-get? sharing-network { equipment-id: equipment-id })
)

;; Get project allocation
(define-read-only (get-project-allocation (project-id (string-ascii 50)))
  (map-get? project-allocations { project-id: project-id })
)

;; Get system statistics
(define-read-only (get-optimization-stats)
  {
    total-schedules: (var-get total-schedules),
    total-usage-records: (var-get total-usage-records),
    total-maintenance-events: (var-get total-maintenance-events),
    system-efficiency: (var-get system-efficiency-score),
    contract-owner: CONTRACT-OWNER
  }
)
