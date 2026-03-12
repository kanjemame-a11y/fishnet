;; FishNet - Blockchain Fishery Monitoring System
;; A comprehensive smart contract for tracking and limiting overfishing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-PARAMS (err u103))
(define-constant ERR-QUOTA-EXCEEDED (err u104))
(define-constant ERR-VESSEL-NOT-LICENSED (err u105))
(define-constant ERR-INSUFFICIENT-FUNDS (err u106))
(define-constant ERR-INVALID-LOCATION (err u107))
(define-constant ERR-CATCH-TOO-LARGE (err u108))

;; Data Variables
(define-data-var next-vessel-id uint u1)
(define-data-var next-catch-id uint u1)
(define-data-var total-registered-vessels uint u0)
(define-data-var system-active bool true)

;; Data Maps

;; Vessel registration and information
(define-map vessels
  { vessel-id: uint }
  {
    owner: principal,
    vessel-name: (string-ascii 50),
    license-number: (string-ascii 30),
    vessel-type: (string-ascii 20),
    max-capacity: uint,
    registration-block: uint,
    licensed: bool,
    active: bool,
    total-catches: uint,
    last-activity: uint
  }
)

;; Species quota management
(define-map species-quotas
  { species: (string-ascii 30) }
  {
    total-quota: uint,
    used-quota: uint,
    price-per-kg: uint,
    season-start: uint,
    season-end: uint,
    min-size: uint,
    active: bool
  }
)

;; Individual catch records
(define-map catch-records
  { catch-id: uint }
  {
    vessel-id: uint,
    species: (string-ascii 30),
    quantity: uint,
    location-lat: int,
    location-lon: int,
    catch-time: uint,
    recorded-by: principal,
    verified: bool,
    value: uint
  }
)

;; Vessel daily catch totals by species
(define-map vessel-daily-catches
  { vessel-id: uint, species: (string-ascii 30), date: uint }
  { quantity: uint }
)

;; Compliance tracking
(define-map vessel-compliance
  { vessel-id: uint }
  {
    violations: uint,
    warnings: uint,
    last-violation: uint,
    compliance-score: uint,
    suspended: bool
  }
)

;; Authorization for vessel operators
(define-map vessel-operators
  { vessel-id: uint, operator: principal }
  { authorized: bool, role: (string-ascii 20) }
)

;; Read-only functions

;; Get vessel information
(define-read-only (get-vessel (vessel-id uint))
  (map-get? vessels { vessel-id: vessel-id })
)

;; Get species quota information
(define-read-only (get-species-quota (species (string-ascii 30)))
  (map-get? species-quotas { species: species })
)

;; Get catch record
(define-read-only (get-catch-record (catch-id uint))
  (map-get? catch-records { catch-id: catch-id })
)

;; Check remaining quota for species
(define-read-only (get-remaining-quota (species (string-ascii 30)))
  (match (map-get? species-quotas { species: species })
    quota-data (ok (- (get total-quota quota-data) (get used-quota quota-data)))
    ERR-NOT-FOUND
  )
)

;; Get vessel compliance status
(define-read-only (get-vessel-compliance (vessel-id uint))
  (map-get? vessel-compliance { vessel-id: vessel-id })
)

;; Check if vessel is authorized to operate
(define-read-only (is-vessel-authorized (vessel-id uint) (operator principal))
  (match (map-get? vessels { vessel-id: vessel-id })
    vessel-data
      (or (is-eq (get owner vessel-data) operator)
          (default-to false (get authorized (map-get? vessel-operators { vessel-id: vessel-id, operator: operator }))))
    false
  )
)

;; Get total registered vessels
(define-read-only (get-total-vessels)
  (var-get total-registered-vessels)
)

;; Get system status
(define-read-only (get-system-status)
  {
    active: (var-get system-active),
    total-vessels: (var-get total-registered-vessels),
    next-vessel-id: (var-get next-vessel-id),
    next-catch-id: (var-get next-catch-id)
  }
)

;; Get vessel daily catch total
(define-read-only (get-vessel-daily-catch (vessel-id uint) (species (string-ascii 30)) (date uint))
  (default-to u0 (get quantity (map-get? vessel-daily-catches { vessel-id: vessel-id, species: species, date: date })))
)

;; Public functions

;; Register a new fishing vessel
(define-public (register-vessel 
    (vessel-name (string-ascii 50))
    (license-number (string-ascii 30))
    (vessel-type (string-ascii 20))
    (max-capacity uint))
  (let
    (
      (vessel-id (var-get next-vessel-id))
    )
    (asserts! (var-get system-active) ERR-OWNER-ONLY)
    (asserts! (> max-capacity u0) ERR-INVALID-PARAMS)
    (asserts! (> (len vessel-name) u0) ERR-INVALID-PARAMS)
    (asserts! (> (len license-number) u0) ERR-INVALID-PARAMS)
    
    (map-set vessels
      { vessel-id: vessel-id }
      {
        owner: tx-sender,
        vessel-name: vessel-name,
        license-number: license-number,
        vessel-type: vessel-type,
        max-capacity: max-capacity,
        registration-block: stacks-block-height,
        licensed: true,
        active: true,
        total-catches: u0,
        last-activity: stacks-block-height
      }
    )
    
    (map-set vessel-compliance
      { vessel-id: vessel-id }
      {
        violations: u0,
        warnings: u0,
        last-violation: u0,
        compliance-score: u100,
        suspended: false
      }
    )
    
    (var-set next-vessel-id (+ vessel-id u1))
    (var-set total-registered-vessels (+ (var-get total-registered-vessels) u1))
    (ok vessel-id)
  )
)

;; Set fishing quota for a species (owner only)
(define-public (set-species-quota
    (species (string-ascii 30))
    (total-quota uint)
    (price-per-kg uint)
    (season-start uint)
    (season-end uint)
    (min-size uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
    (asserts! (> total-quota u0) ERR-INVALID-PARAMS)
    (asserts! (> (len species) u0) ERR-INVALID-PARAMS)
    (asserts! (> season-end season-start) ERR-INVALID-PARAMS)
    
    (map-set species-quotas
      { species: species }
      {
        total-quota: total-quota,
        used-quota: u0,
        price-per-kg: price-per-kg,
        season-start: season-start,
        season-end: season-end,
        min-size: min-size,
        active: true
      }
    )
    (ok true)
  )
)

;; Record a fishing catch
(define-public (record-catch
    (vessel-id uint)
    (species (string-ascii 30))
    (quantity uint)
    (location-lat int)
    (location-lon int))
  (let
    (
      (catch-id (var-get next-catch-id))
      (current-date (/ stacks-block-height u144)) ;; Approximate daily blocks
    )
    (asserts! (var-get system-active) ERR-OWNER-ONLY)
    (asserts! (> quantity u0) ERR-INVALID-PARAMS)
    (asserts! (<= quantity u50000) ERR-CATCH-TOO-LARGE) ;; Max 50,000 kg per catch
    (asserts! (and (>= location-lat -90000000) (<= location-lat 90000000)) ERR-INVALID-LOCATION)
    (asserts! (and (>= location-lon -180000000) (<= location-lon 180000000)) ERR-INVALID-LOCATION)
    
    ;; Check vessel exists and is authorized
    (match (map-get? vessels { vessel-id: vessel-id })
      vessel-data
        (begin
          (asserts! (get licensed vessel-data) ERR-VESSEL-NOT-LICENSED)
          (asserts! (get active vessel-data) ERR-VESSEL-NOT-LICENSED)
          (asserts! (is-vessel-authorized vessel-id tx-sender) ERR-OWNER-ONLY)
          
          ;; Check if vessel is suspended
          (match (map-get? vessel-compliance { vessel-id: vessel-id })
            compliance-data
              (asserts! (not (get suspended compliance-data)) ERR-VESSEL-NOT-LICENSED)
            true
          )
          
          ;; Check quota availability
          (match (map-get? species-quotas { species: species })
            quota-data
              (begin
                (asserts! (get active quota-data) ERR-NOT-FOUND)
                (asserts! (<= (+ (get used-quota quota-data) quantity) (get total-quota quota-data)) ERR-QUOTA-EXCEEDED)
                
                ;; Update quota usage
                (map-set species-quotas
                  { species: species }
                  (merge quota-data { used-quota: (+ (get used-quota quota-data) quantity) })
                )
                
                ;; Record the catch
                (map-set catch-records
                  { catch-id: catch-id }
                  {
                    vessel-id: vessel-id,
                    species: species,
                    quantity: quantity,
                    location-lat: location-lat,
                    location-lon: location-lon,
                    catch-time: stacks-block-height,
                    recorded-by: tx-sender,
                    verified: false,
                    value: (* quantity (get price-per-kg quota-data))
                  }
                )
                
                ;; Update vessel daily catch totals
                (let ((current-daily-catch (get-vessel-daily-catch vessel-id species current-date)))
                  (map-set vessel-daily-catches
                    { vessel-id: vessel-id, species: species, date: current-date }
                    { quantity: (+ current-daily-catch quantity) }
                  )
                )
                
                ;; Update vessel statistics
                (map-set vessels
                  { vessel-id: vessel-id }
                  (merge vessel-data 
                    { 
                      total-catches: (+ (get total-catches vessel-data) u1),
                      last-activity: stacks-block-height
                    }
                  )
                )
                
                (var-set next-catch-id (+ catch-id u1))
                (ok catch-id)
              )
            ERR-NOT-FOUND
          )
        )
      ERR-NOT-FOUND
    )
  )
)

;; Authorize vessel operator
(define-public (authorize-vessel-operator (vessel-id uint) (operator principal) (role (string-ascii 20)))
  (match (map-get? vessels { vessel-id: vessel-id })
    vessel-data
      (begin
        (asserts! (is-eq tx-sender (get owner vessel-data)) ERR-OWNER-ONLY)
        (map-set vessel-operators
          { vessel-id: vessel-id, operator: operator }
          { authorized: true, role: role }
        )
        (ok true)
      )
    ERR-NOT-FOUND
  )
)

;; Revoke vessel operator authorization
(define-public (revoke-vessel-operator (vessel-id uint) (operator principal))
  (match (map-get? vessels { vessel-id: vessel-id })
    vessel-data
      (begin
        (asserts! (is-eq tx-sender (get owner vessel-data)) ERR-OWNER-ONLY)
        (map-delete vessel-operators { vessel-id: vessel-id, operator: operator })
        (ok true)
      )
    ERR-NOT-FOUND
  )
)

;; Update vessel license status (owner only)
(define-public (update-vessel-license (vessel-id uint) (licensed bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
    (match (map-get? vessels { vessel-id: vessel-id })
      vessel-data
        (begin
          (map-set vessels
            { vessel-id: vessel-id }
            (merge vessel-data { licensed: licensed })
          )
          (ok true)
        )
      ERR-NOT-FOUND
    )
  )
)

;; Issue violation to vessel (owner only)
(define-public (issue-violation (vessel-id uint) (suspend bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
    (match (map-get? vessel-compliance { vessel-id: vessel-id })
      compliance-data
        (let
          (
            (new-violations (+ (get violations compliance-data) u1))
            (new-score (if (> (get compliance-score compliance-data) u10) 
                         (- (get compliance-score compliance-data) u10) 
                         u0))
          )
          (map-set vessel-compliance
            { vessel-id: vessel-id }
            (merge compliance-data 
              {
                violations: new-violations,
                last-violation: stacks-block-height,
                compliance-score: new-score,
                suspended: suspend
              }
            )
          )
          (ok true)
        )
      ;; Create compliance record if doesn't exist
      (begin
        (map-set vessel-compliance
          { vessel-id: vessel-id }
          {
            violations: u1,
            warnings: u0,
            last-violation: stacks-block-height,
            compliance-score: u90,
            suspended: suspend
          }
        )
        (ok true)
      )
    )
  )
)

;; Verify catch record (owner only)
(define-public (verify-catch (catch-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
    (match (map-get? catch-records { catch-id: catch-id })
      catch-data
        (begin
          (map-set catch-records
            { catch-id: catch-id }
            (merge catch-data { verified: true })
          )
          (ok true)
        )
      ERR-NOT-FOUND
    )
  )
)

;; Toggle system active status (owner only)
(define-public (toggle-system-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
    (var-set system-active (not (var-get system-active)))
    (ok (var-get system-active))
  )
)

;; title: fishery-monitor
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

