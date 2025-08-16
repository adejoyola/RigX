;; RigX - A Deep Space Mining Contract
;; This contract allows miners to deploy STX mining rigs and earn stellar rewards with cosmic amplifiers

;; Error codes
(define-constant ERR-NOT-CHIEF-ENGINEER (err u100))
(define-constant ERR-INSUFFICIENT-RESOURCES (err u101))
(define-constant ERR-NO-MINING-RIG (err u102))
(define-constant ERR-ENERGY-DEPLETED (err u103))
(define-constant ERR-SOLAR-STORM (err u104))
(define-constant ERR-STATION-LOCKDOWN (err u105))

;; Contract constants
(define-constant CHIEF-ENGINEER tx-sender)
(define-constant MIN-RIG-DEPLOYMENT u1000000) ;; 1 STX minimum deployment
(define-constant STELLAR-CYCLES-PER-DAY u144) ;; Approximately 144 stellar cycles per day
(define-constant COSMIC-AMPLIFIER-THRESHOLD u21600) ;; 150 days to unlock cosmic amplifiers
(define-constant COSMIC-AMPLIFIER-BOOST u200) ;; 2x boost (200/100)
(define-constant BASE-MINING-YIELD u5) ;; 5% annual base yield

;; Data variables
(define-data-var station-locked bool false)
(define-data-var total-deployed-rigs uint u0)
(define-data-var stellar-reward-reserves uint u0)

;; Data maps
(define-map mining-operations
  { miner: principal }
  {
    rig-power: uint,
    deployment-cycle: uint,
    last-harvest-cycle: uint,
    total-harvested: uint
  }
)

(define-map cosmic-amplifier-status
  { miner: principal }
  {
    amplifier-active: bool,
    amplifier-activation-cycle: uint,
    mining-days: uint
  }
)

;; Read-only functions

;; Get mining operation data for a miner
(define-read-only (get-mining-operation (miner principal))
  (map-get? mining-operations { miner: miner })
)

;; Get cosmic amplifier status for a miner
(define-read-only (get-cosmic-amplifier-status (miner principal))
  (map-get? cosmic-amplifier-status { miner: miner })
)

;; Calculate pending stellar harvest for a miner
(define-read-only (calculate-pending-harvest (miner principal))
  (match (map-get? mining-operations { miner: miner })
    operation-data
    (let
      (
        (cycles-mining (- stacks-block-height (get last-harvest-cycle operation-data)))
        (base-yield (/ (* (get rig-power operation-data) BASE-MINING-YIELD cycles-mining) (* u365 STELLAR-CYCLES-PER-DAY u100)))
        (amplifier-online (default-to false (get amplifier-active (map-get? cosmic-amplifier-status { miner: miner }))))
        (yield-modifier (if amplifier-online COSMIC-AMPLIFIER-BOOST u100))
      )
      (ok (/ (* base-yield yield-modifier) u100))
    )
    (ok u0)
  )
)

;; Get total deployed mining rigs
(define-read-only (get-total-deployed-rigs)
  (var-get total-deployed-rigs)
)

;; Get stellar reward reserves
(define-read-only (get-stellar-reserves)
  (var-get stellar-reward-reserves)
)

;; Check if station is in lockdown
(define-read-only (is-station-locked)
  (var-get station-locked)
)

;; Private functions

;; Update cosmic amplifier status based on mining duration
(define-private (update-amplifier-status (miner principal))
  (match (map-get? mining-operations { miner: miner })
    operation-data
    (let
      (
        (mining-duration (- stacks-block-height (get deployment-cycle operation-data)))
        (current-amplifier (default-to 
          { amplifier-active: false, amplifier-activation-cycle: u0, mining-days: u0 }
          (map-get? cosmic-amplifier-status { miner: miner })
        ))
      )
      (if (>= mining-duration COSMIC-AMPLIFIER-THRESHOLD)
        (map-set cosmic-amplifier-status 
          { miner: miner }
          {
            amplifier-active: true,
            amplifier-activation-cycle: (if (get amplifier-active current-amplifier) 
              (get amplifier-activation-cycle current-amplifier) 
              stacks-block-height),
            mining-days: (/ mining-duration STELLAR-CYCLES-PER-DAY)
          }
        )
        (map-set cosmic-amplifier-status 
          { miner: miner }
          {
            amplifier-active: false,
            amplifier-activation-cycle: u0,
            mining-days: (/ mining-duration STELLAR-CYCLES-PER-DAY)
          }
        )
      )
      true
    )
    false
  )
)

;; Public functions

;; Deploy mining rig
(define-public (deploy-mining-rig (power uint))
  (begin
    (asserts! (not (var-get station-locked)) ERR-STATION-LOCKDOWN)
    (asserts! (>= power MIN-RIG-DEPLOYMENT) ERR-INSUFFICIENT-RESOURCES)
    (asserts! (>= (stx-get-balance tx-sender) power) ERR-ENERGY-DEPLETED)
    
    (match (stx-transfer? power tx-sender (as-contract tx-sender))
      success
      (let
        (
          (existing-operation (map-get? mining-operations { miner: tx-sender }))
        )
        (match existing-operation
          current-operation
          ;; Upgrade existing mining rig
          (begin
            (map-set mining-operations
              { miner: tx-sender }
              {
                rig-power: (+ (get rig-power current-operation) power),
                deployment-cycle: (get deployment-cycle current-operation),
                last-harvest-cycle: stacks-block-height,
                total-harvested: (get total-harvested current-operation)
              }
            )
            (var-set total-deployed-rigs (+ (var-get total-deployed-rigs) power))
            (update-amplifier-status tx-sender)
            (ok true)
          )
          ;; Deploy new mining rig
          (begin
            (map-set mining-operations
              { miner: tx-sender }
              {
                rig-power: power,
                deployment-cycle: stacks-block-height,
                last-harvest-cycle: stacks-block-height,
                total-harvested: u0
              }
            )
            (map-set cosmic-amplifier-status
              { miner: tx-sender }
              {
                amplifier-active: false,
                amplifier-activation-cycle: u0,
                mining-days: u0
              }
            )
            (var-set total-deployed-rigs (+ (var-get total-deployed-rigs) power))
            (ok true)
          )
        )
      )
      error ERR-ENERGY-DEPLETED
    )
  )
)

;; Harvest stellar rewards
(define-public (harvest-stellar-rewards)
  (begin
    (asserts! (not (var-get station-locked)) ERR-STATION-LOCKDOWN)
    
    (match (map-get? mining-operations { miner: tx-sender })
      operation-data
      (let
        (
          (pending-harvest (unwrap! (calculate-pending-harvest tx-sender) ERR-INSUFFICIENT-RESOURCES))
        )
        (asserts! (> pending-harvest u0) ERR-INSUFFICIENT-RESOURCES)
        (asserts! (>= (var-get stellar-reward-reserves) pending-harvest) ERR-ENERGY-DEPLETED)
        
        (match (as-contract (stx-transfer? pending-harvest tx-sender tx-sender))
          success
          (begin
            (map-set mining-operations
              { miner: tx-sender }
              (merge operation-data 
                {
                  last-harvest-cycle: stacks-block-height,
                  total-harvested: (+ (get total-harvested operation-data) pending-harvest)
                }
              )
            )
            (var-set stellar-reward-reserves (- (var-get stellar-reward-reserves) pending-harvest))
            (update-amplifier-status tx-sender)
            (ok pending-harvest)
          )
          error ERR-ENERGY-DEPLETED
        )
      )
      ERR-NO-MINING-RIG
    )
  )
)

;; Decommission mining rig
(define-public (decommission-rig (power uint))
  (begin
    (asserts! (not (var-get station-locked)) ERR-STATION-LOCKDOWN)
    (asserts! (> power u0) ERR-INSUFFICIENT-RESOURCES)
    
    (match (map-get? mining-operations { miner: tx-sender })
      operation-data
      (begin
        (asserts! (>= (get rig-power operation-data) power) ERR-ENERGY-DEPLETED)
        
        ;; Harvest any pending rewards first
        (try! (harvest-stellar-rewards))
        
        (let
          (
            (remaining-power (- (get rig-power operation-data) power))
          )
          (if (is-eq remaining-power u0)
            ;; Remove operation completely
            (begin
              (map-delete mining-operations { miner: tx-sender })
              (map-delete cosmic-amplifier-status { miner: tx-sender })
            )
            ;; Update operation with remaining power
            (map-set mining-operations
              { miner: tx-sender }
              (merge operation-data { rig-power: remaining-power })
            )
          )
          
          (match (as-contract (stx-transfer? power tx-sender tx-sender))
            success
            (begin
              (var-set total-deployed-rigs (- (var-get total-deployed-rigs) power))
              (ok power)
            )
            error ERR-ENERGY-DEPLETED
          )
        )
      )
      ERR-NO-MINING-RIG
    )
  )
)

;; Emergency rig evacuation (forfeits rewards)
(define-public (emergency-rig-evacuation)
  (begin
    (match (map-get? mining-operations { miner: tx-sender })
      operation-data
      (let
        (
          (deployed-power (get rig-power operation-data))
        )
        (map-delete mining-operations { miner: tx-sender })
        (map-delete cosmic-amplifier-status { miner: tx-sender })
        
        (match (as-contract (stx-transfer? deployed-power tx-sender tx-sender))
          success
          (begin
            (var-set total-deployed-rigs (- (var-get total-deployed-rigs) deployed-power))
            (ok deployed-power)
          )
          error ERR-ENERGY-DEPLETED
        )
      )
      ERR-NO-MINING-RIG
    )
  )
)

;; Chief Engineer functions

;; Refill stellar reward reserves
(define-public (refill-stellar-reserves (amount uint))
  (begin
    (asserts! (is-eq tx-sender CHIEF-ENGINEER) ERR-NOT-CHIEF-ENGINEER)
    (asserts! (> amount u0) ERR-INSUFFICIENT-RESOURCES)
    
    (match (stx-transfer? amount tx-sender (as-contract tx-sender))
      success
      (begin
        (var-set stellar-reward-reserves (+ (var-get stellar-reward-reserves) amount))
        (ok true)
      )
      error ERR-ENERGY-DEPLETED
    )
  )
)

;; Toggle station lockdown
(define-public (set-station-lockdown (locked bool))
  (begin
    (asserts! (is-eq tx-sender CHIEF-ENGINEER) ERR-NOT-CHIEF-ENGINEER)
    (var-set station-locked locked)
    (ok true)
  )
)

;; Engineering emergency withdrawal
(define-public (emergency-engineering-withdrawal (amount uint))
  (begin
    (asserts! (is-eq tx-sender CHIEF-ENGINEER) ERR-NOT-CHIEF-ENGINEER)
    (asserts! (> amount u0) ERR-INSUFFICIENT-RESOURCES)
    
    (match (as-contract (stx-transfer? amount tx-sender CHIEF-ENGINEER))
      success (ok true)
      error ERR-ENERGY-DEPLETED
    )
  )
)