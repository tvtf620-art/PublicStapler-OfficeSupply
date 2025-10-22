;; Stapler Station Registry Contract
;; Map stapler locations with staple inventory, hole punch availability, and clipper functionality

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var station-counter uint u0)

;; Station status enum: active, maintenance, inactive
(define-constant status-active u1)
(define-constant status-maintenance u2)
(define-constant status-inactive u3)

;; Data Maps
(define-map stations
  { station-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 200),
    owner: principal,
    staple-count: uint,
    staple-capacity: uint,
    has-hole-punch: bool,
    has-clipper: bool,
    status: uint,
    created-at: uint,
    last-updated: uint
  }
)

(define-map station-equipment
  { station-id: uint }
  {
    stapler-model: (string-ascii 50),
    hole-punch-type: (string-ascii 50),
    clipper-type: (string-ascii 50),
    accessibility-notes: (string-ascii 200)
  }
)

(define-map user-stations
  { user: principal, station-id: uint }
  { is-manager: bool }
)

;; Read-only functions
(define-read-only (get-station (station-id uint))
  (map-get? stations { station-id: station-id })
)

(define-read-only (get-station-equipment (station-id uint))
  (map-get? station-equipment { station-id: station-id })
)

(define-read-only (get-station-counter)
  (ok (var-get station-counter))
)

(define-read-only (is-station-manager (station-id uint) (user principal))
  (default-to false 
    (get is-manager (map-get? user-stations { user: user, station-id: station-id }))
  )
)

(define-read-only (get-staple-level (station-id uint))
  (match (map-get? stations { station-id: station-id })
    station (ok {
      current: (get staple-count station),
      capacity: (get staple-capacity station),
      percentage: (/ (* (get staple-count station) u100) (get staple-capacity station))
    })
    err-not-found
  )
)

(define-read-only (check-equipment-available (station-id uint))
  (match (map-get? stations { station-id: station-id })
    station (ok {
      has-stapler: true,
      has-hole-punch: (get has-hole-punch station),
      has-clipper: (get has-clipper station),
      status: (get status station)
    })
    err-not-found
  )
)

;; Public functions
(define-public (register-station 
  (name (string-ascii 100))
  (location (string-ascii 200))
  (staple-capacity uint)
  (has-hole-punch bool)
  (has-clipper bool)
)
  (let
    (
      (new-station-id (+ (var-get station-counter) u1))
    )
    (asserts! (> staple-capacity u0) err-invalid-input)
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> (len location) u0) err-invalid-input)
    
    (map-set stations
      { station-id: new-station-id }
      {
        name: name,
        location: location,
        owner: tx-sender,
        staple-count: u0,
        staple-capacity: staple-capacity,
        has-hole-punch: has-hole-punch,
        has-clipper: has-clipper,
        status: status-active,
        created-at: burn-block-height,
        last-updated: burn-block-height
      }
    )
    
    (map-set user-stations
      { user: tx-sender, station-id: new-station-id }
      { is-manager: true }
    )
    
    (var-set station-counter new-station-id)
    (ok new-station-id)
  )
)

(define-public (update-staple-count (station-id uint) (new-count uint))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-not-found))
    )
    (asserts! (is-station-manager station-id tx-sender) err-unauthorized)
    (asserts! (<= new-count (get staple-capacity station)) err-invalid-input)
    
    (map-set stations
      { station-id: station-id }
      (merge station {
        staple-count: new-count,
        last-updated: burn-block-height
      })
    )
    (ok true)
  )
)

(define-public (refill-staples (station-id uint) (additional-count uint))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-not-found))
      (new-count (+ (get staple-count station) additional-count))
    )
    (asserts! (is-station-manager station-id tx-sender) err-unauthorized)
    (asserts! (<= new-count (get staple-capacity station)) err-invalid-input)
    
    (map-set stations
      { station-id: station-id }
      (merge station {
        staple-count: new-count,
        last-updated: burn-block-height
      })
    )
    (ok new-count)
  )
)

(define-public (use-staples (station-id uint) (count uint))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-not-found))
      (current-count (get staple-count station))
    )
    (asserts! (>= current-count count) err-invalid-input)
    (asserts! (is-eq (get status station) status-active) err-unauthorized)
    
    (map-set stations
      { station-id: station-id }
      (merge station {
        staple-count: (- current-count count),
        last-updated: burn-block-height
      })
    )
    (ok (- current-count count))
  )
)

(define-public (update-station-status (station-id uint) (new-status uint))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-not-found))
    )
    (asserts! (is-station-manager station-id tx-sender) err-unauthorized)
    (asserts! (or (is-eq new-status status-active) 
                  (or (is-eq new-status status-maintenance) 
                      (is-eq new-status status-inactive))) 
              err-invalid-input)
    
    (map-set stations
      { station-id: station-id }
      (merge station {
        status: new-status,
        last-updated: burn-block-height
      })
    )
    (ok true)
  )
)

(define-public (set-equipment-details
  (station-id uint)
  (stapler-model (string-ascii 50))
  (hole-punch-type (string-ascii 50))
  (clipper-type (string-ascii 50))
  (accessibility-notes (string-ascii 200))
)
  (begin
    (asserts! (is-station-manager station-id tx-sender) err-unauthorized)
    (asserts! (is-some (map-get? stations { station-id: station-id })) err-not-found)
    
    (map-set station-equipment
      { station-id: station-id }
      {
        stapler-model: stapler-model,
        hole-punch-type: hole-punch-type,
        clipper-type: clipper-type,
        accessibility-notes: accessibility-notes
      }
    )
    (ok true)
  )
)

(define-public (add-station-manager (station-id uint) (new-manager principal))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner station)) err-unauthorized)
    
    (map-set user-stations
      { user: new-manager, station-id: station-id }
      { is-manager: true }
    )
    (ok true)
  )
)

(define-public (remove-station-manager (station-id uint) (manager principal))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner station)) err-unauthorized)
    (asserts! (not (is-eq manager (get owner station))) err-unauthorized)
    
    (map-delete user-stations { user: manager, station-id: station-id })
    (ok true)
  )
)

(define-public (update-equipment-status
  (station-id uint)
  (has-hole-punch bool)
  (has-clipper bool)
)
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-not-found))
    )
    (asserts! (is-station-manager station-id tx-sender) err-unauthorized)
    
    (map-set stations
      { station-id: station-id }
      (merge station {
        has-hole-punch: has-hole-punch,
        has-clipper: has-clipper,
        last-updated: burn-block-height
      })
    )
    (ok true)
  )
)

;; title: stapler-station-registry
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

