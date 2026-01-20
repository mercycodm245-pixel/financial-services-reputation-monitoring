(define-constant err-invalid-amount (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-monitor-not-found (err u102))
(define-constant err-invalid-sentiment (err u103))

(define-data-var monitor-counter uint u0)

(define-map brand-monitors
  { monitor-id: uint }
  {
    firm: principal,
    brand-name: (string-ascii 60),
    monitoring-status: (string-ascii 20),
    online-mentions: uint,
    last-updated: uint
  }
)

(define-map sentiment-scores
  { monitor-id: uint, timestamp: uint }
  {
    positive-count: uint,
    neutral-count: uint,
    negative-count: uint,
    sentiment-index: uint
  }
)

(define-map crisis-alerts
  { monitor-id: uint, alert-id: uint }
  {
    severity-level: uint,
    alert-message: (string-ascii 100),
    detected-at: uint,
    status: (string-ascii 15)
  }
)

(define-public (register-brand-monitor
  (brand-name (string-ascii 60)))
  (let ((monitor-id (var-get monitor-counter)))
    (map-set brand-monitors
      { monitor-id: monitor-id }
      {
        firm: tx-sender,
        brand-name: brand-name,
        monitoring-status: "active",
        online-mentions: u0,
        last-updated: burn-block-height
      }
    )
    (var-set monitor-counter (+ monitor-id u1))
    (ok monitor-id)
  )
)

(define-public (record-sentiment-analysis
  (monitor-id uint)
  (timestamp uint)
  (positive uint)
  (neutral uint)
  (negative uint)
  (sentiment-idx uint))
  (let ((monitor (map-get? brand-monitors { monitor-id: monitor-id })))
    (asserts! (is-some monitor) err-monitor-not-found)
    (asserts! (is-eq tx-sender (get firm (unwrap-panic monitor))) err-unauthorized)
    (asserts! (or (and (>= sentiment-idx u0) (<= sentiment-idx u100))) err-invalid-sentiment)
    (map-set sentiment-scores
      { monitor-id: monitor-id, timestamp: timestamp }
      {
        positive-count: positive,
        neutral-count: neutral,
        negative-count: negative,
        sentiment-index: sentiment-idx
      }
    )
    (ok true)
  )
)

(define-public (log-crisis-alert
  (monitor-id uint)
  (alert-id uint)
  (severity uint)
  (message (string-ascii 100)))
  (let ((monitor (map-get? brand-monitors { monitor-id: monitor-id })))
    (asserts! (is-some monitor) err-monitor-not-found)
    (asserts! (is-eq tx-sender (get firm (unwrap-panic monitor))) err-unauthorized)
    (asserts! (and (>= severity u1) (<= severity u5)) err-invalid-amount)
    (map-set crisis-alerts
      { monitor-id: monitor-id, alert-id: alert-id }
      {
        severity-level: severity,
        alert-message: message,
        detected-at: burn-block-height,
        status: "active"
      }
    )
    (ok true)
  )
)

(define-public (update-crisis-status
  (monitor-id uint)
  (alert-id uint)
  (new-status (string-ascii 15)))
  (let ((monitor (map-get? brand-monitors { monitor-id: monitor-id }))
        (alert (map-get? crisis-alerts { monitor-id: monitor-id, alert-id: alert-id })))
    (asserts! (is-some monitor) err-monitor-not-found)
    (asserts! (is-some alert) err-invalid-amount)
    (asserts! (is-eq tx-sender (get firm (unwrap-panic monitor))) err-unauthorized)
    (map-set crisis-alerts
      { monitor-id: monitor-id, alert-id: alert-id }
      (merge (unwrap-panic alert) { status: new-status })
    )
    (ok true)
  )
)

(define-public (update-mention-count
  (monitor-id uint)
  (mention-count uint))
  (let ((monitor (map-get? brand-monitors { monitor-id: monitor-id })))
    (asserts! (is-some monitor) err-monitor-not-found)
    (asserts! (is-eq tx-sender (get firm (unwrap-panic monitor))) err-unauthorized)
    (map-set brand-monitors
      { monitor-id: monitor-id }
      (merge (unwrap-panic monitor) { online-mentions: mention-count, last-updated: burn-block-height })
    )
    (ok true)
  )
)

(define-read-only (get-brand-monitor (monitor-id uint))
  (map-get? brand-monitors { monitor-id: monitor-id })
)

(define-read-only (get-sentiment-score
  (monitor-id uint)
  (timestamp uint))
  (map-get? sentiment-scores { monitor-id: monitor-id, timestamp: timestamp })
)

(define-read-only (get-crisis-alert
  (monitor-id uint)
  (alert-id uint))
  (map-get? crisis-alerts { monitor-id: monitor-id, alert-id: alert-id })
)

(define-read-only (get-monitor-counter)
  (var-get monitor-counter)
)
