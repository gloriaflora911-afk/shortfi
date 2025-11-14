;; ShortFi Market - Decentralized Short Film Marketplace
;; A blockchain platform for filmmakers to submit, curate, and monetize short films

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-not-staked (err u107))
(define-constant err-cooldown-active (err u108))
(define-constant err-invalid-parameters (err u109))
(define-constant err-already-purchased (err u110))
(define-constant err-film-inactive (err u111))

;; Fee constants (in micro-STX)
(define-constant submission-fee u1000000) ;; 1 STX
(define-constant purchase-price u5000000) ;; 5 STX
(define-constant platform-fee-percentage u10) ;; 10%
(define-constant min-stake-amount u100000) ;; 0.1 STX
(define-constant featured-threshold u1000) ;; Min votes to be featured
(define-constant cooldown-period u144) ;; ~24 hours in blocks

;; Data Variables
(define-data-var film-counter uint u0)
(define-data-var total-staked uint u0)
(define-data-var platform-treasury uint u0)
(define-data-var total-films-submitted uint u0)
(define-data-var total-votes-cast uint u0)

;; Data Maps

;; Film storage with comprehensive metadata
(define-map films
  { film-id: uint }
  {
    filmmaker: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    ipfs-hash: (string-ascii 64),
    duration-seconds: uint,
    submission-block: uint,
    total-votes: uint,
    total-earnings: uint,
    purchase-count: uint,
    is-active: bool,
    featured: bool
  }
)

;; Track filmmaker submissions
(define-map filmmaker-films
  { filmmaker: principal, index: uint }
  { film-id: uint }
)

(define-map filmmaker-film-count
  { filmmaker: principal }
  { count: uint }
)

;; Vote tracking
(define-map film-votes
  { film-id: uint, voter: principal }
  { 
    vote-weight: uint,
    voted-at: uint
  }
)

;; Purchase tracking
(define-map film-purchases
  { film-id: uint, buyer: principal }
  {
    purchased-at: uint,
    amount-paid: uint
  }
)

;; Staking system
(define-map staker-info
  { staker: principal }
  {
    amount-staked: uint,
    staked-at: uint,
    last-reward-claim: uint,
    total-votes-cast: uint,
    unstake-initiated: bool,
    unstake-available-at: uint
  }
)

;; Tips and donations
(define-map filmmaker-tips
  { filmmaker: principal }
  { total-tips: uint }
)

;; Read-only functions

(define-read-only (get-film (film-id uint))
  (map-get? films { film-id: film-id })
)

(define-read-only (get-film-count)
  (var-get film-counter)
)

(define-read-only (get-total-staked)
  (var-get total-staked)
)

(define-read-only (get-platform-treasury)
  (var-get platform-treasury)
)

(define-read-only (get-filmmaker-film-count (filmmaker principal))
  (default-to 
    { count: u0 }
    (map-get? filmmaker-film-count { filmmaker: filmmaker })
  )
)

(define-read-only (get-filmmaker-film-by-index (filmmaker principal) (index uint))
  (map-get? filmmaker-films { filmmaker: filmmaker, index: index })
)

(define-read-only (has-voted (film-id uint) (voter principal))
  (is-some (map-get? film-votes { film-id: film-id, voter: voter }))
)

(define-read-only (get-vote-info (film-id uint) (voter principal))
  (map-get? film-votes { film-id: film-id, voter: voter })
)

(define-read-only (has-purchased (film-id uint) (buyer principal))
  (is-some (map-get? film-purchases { film-id: film-id, buyer: buyer }))
)

(define-read-only (get-purchase-info (film-id uint) (buyer principal))
  (map-get? film-purchases { film-id: film-id, buyer: buyer })
)

(define-read-only (get-staker-info (staker principal))
  (map-get? staker-info { staker: staker })
)

(define-read-only (get-filmmaker-tips (filmmaker principal))
  (default-to
    { total-tips: u0 }
    (map-get? filmmaker-tips { filmmaker: filmmaker })
  )
)

(define-read-only (calculate-voting-power (staker principal))
  (let
    (
      (staker-data (get-staker-info staker))
    )
    (match staker-data
      info (/ (get amount-staked info) u1000)
      u0
    )
  )
)

(define-read-only (get-platform-stats)
  {
    total-films: (var-get film-counter),
    total-staked: (var-get total-staked),
    treasury: (var-get platform-treasury),
    total-votes: (var-get total-votes-cast)
  }
)

;; Public functions

;; Submit a new film to the platform
(define-public (submit-film 
  (title (string-ascii 100))
  (description (string-utf8 500))
  (ipfs-hash (string-ascii 64))
  (duration-seconds uint))
  (let
    (
      (new-film-id (+ (var-get film-counter) u1))
      (filmmaker-count (get count (get-filmmaker-film-count tx-sender)))
    )
    ;; Validate parameters
    (asserts! (> (len title) u0) err-invalid-parameters)
    (asserts! (> (len description) u0) err-invalid-parameters)
    (asserts! (> (len ipfs-hash) u0) err-invalid-parameters)
    (asserts! (> duration-seconds u0) err-invalid-parameters)
    
    ;; Transfer submission fee
    (try! (stx-transfer? submission-fee tx-sender (as-contract tx-sender)))
    
    ;; Store film data
    (map-set films
      { film-id: new-film-id }
      {
        filmmaker: tx-sender,
        title: title,
        description: description,
        ipfs-hash: ipfs-hash,
        duration-seconds: duration-seconds,
        submission-block: stacks-block-height,
        total-votes: u0,
        total-earnings: u0,
        purchase-count: u0,
        is-active: true,
        featured: false
      }
    )
    
    ;; Update filmmaker's film index
    (map-set filmmaker-films
      { filmmaker: tx-sender, index: filmmaker-count }
      { film-id: new-film-id }
    )
    
    (map-set filmmaker-film-count
      { filmmaker: tx-sender }
      { count: (+ filmmaker-count u1) }
    )
    
    ;; Update counters
    (var-set film-counter new-film-id)
    (var-set platform-treasury (+ (var-get platform-treasury) submission-fee))
    
    (ok new-film-id)
  )
)

;; Vote on a film (requires staking)
(define-public (vote-film (film-id uint) (vote-weight uint))
  (let
    (
      (film (unwrap! (get-film film-id) err-not-found))
      (staker-data (unwrap! (get-staker-info tx-sender) err-not-staked))
      (voting-power (calculate-voting-power tx-sender))
    )
    ;; Validations
    (asserts! (get is-active film) err-film-inactive)
    (asserts! (not (has-voted film-id tx-sender)) err-already-voted)
    (asserts! (<= vote-weight voting-power) err-invalid-amount)
    (asserts! (> vote-weight u0) err-invalid-amount)
    
    ;; Record vote
    (map-set film-votes
      { film-id: film-id, voter: tx-sender }
      {
        vote-weight: vote-weight,
        voted-at: stacks-block-height
      }
    )
    
    ;; Update film vote count
    (let
      ((new-vote-total (+ (get total-votes film) vote-weight)))
      (map-set films
        { film-id: film-id }
        (merge film { 
          total-votes: new-vote-total,
          featured: (>= new-vote-total featured-threshold)
        })
      )
    )
    
    ;; Update staker vote count
    (map-set staker-info
      { staker: tx-sender }
      (merge staker-data { 
        total-votes-cast: (+ (get total-votes-cast staker-data) u1)
      })
    )
    
    (var-set total-votes-cast (+ (var-get total-votes-cast) u1))
    
    (ok true)
  )
)

;; Purchase access to a film
(define-public (purchase-film (film-id uint))
  (let
    (
      (film (unwrap! (get-film film-id) err-not-found))
      (filmmaker-payment (/ (* purchase-price (- u100 platform-fee-percentage)) u100))
      (platform-cut (- purchase-price filmmaker-payment))
    )
    ;; Validations
    (asserts! (get is-active film) err-film-inactive)
    (asserts! (not (has-purchased film-id tx-sender)) err-already-purchased)
    
    ;; Transfer payment to filmmaker
    (try! (stx-transfer? filmmaker-payment tx-sender (get filmmaker film)))
    
    ;; Transfer platform fee
    (try! (stx-transfer? platform-cut tx-sender (as-contract tx-sender)))
    
    ;; Record purchase
    (map-set film-purchases
      { film-id: film-id, buyer: tx-sender }
      {
        purchased-at: stacks-block-height,
        amount-paid: purchase-price
      }
    )
    
    ;; Update film stats
    (map-set films
      { film-id: film-id }
      (merge film {
        total-earnings: (+ (get total-earnings film) filmmaker-payment),
        purchase-count: (+ (get purchase-count film) u1)
      })
    )
    
    ;; Update treasury
    (var-set platform-treasury (+ (var-get platform-treasury) platform-cut))
    
    (ok true)
  )
)

;; Stake tokens to gain voting power
(define-public (stake-tokens (amount uint))
  (let
    (
      (existing-stake (get-staker-info tx-sender))
    )
    ;; Validate amount
    (asserts! (>= amount min-stake-amount) err-invalid-amount)
    
    ;; Transfer tokens to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update or create staker info
    (match existing-stake
      current-info
        (map-set staker-info
          { staker: tx-sender }
          (merge current-info {
            amount-staked: (+ (get amount-staked current-info) amount)
          })
        )
      ;; New staker
      (map-set staker-info
        { staker: tx-sender }
        {
          amount-staked: amount,
          staked-at: stacks-block-height,
          last-reward-claim: stacks-block-height,
          total-votes-cast: u0,
          unstake-initiated: false,
          unstake-available-at: u0
        }
      )
    )
    
    ;; Update total staked
    (var-set total-staked (+ (var-get total-staked) amount))
    
    (ok true)
  )
)

;; Initiate unstaking process (with cooldown)
(define-public (initiate-unstake)
  (let
    (
      (staker-data (unwrap! (get-staker-info tx-sender) err-not-staked))
    )
    (asserts! (not (get unstake-initiated staker-data)) err-cooldown-active)
    
    (map-set staker-info
      { staker: tx-sender }
      (merge staker-data {
        unstake-initiated: true,
        unstake-available-at: (+ stacks-block-height cooldown-period)
      })
    )
    
    (ok true)
  )
)

;; Complete unstaking after cooldown
(define-public (complete-unstake)
  (let
    (
      (staker-data (unwrap! (get-staker-info tx-sender) err-not-staked))
      (amount (get amount-staked staker-data))
    )
    ;; Validations
    (asserts! (get unstake-initiated staker-data) err-unauthorized)
    (asserts! (>= stacks-block-height (get unstake-available-at staker-data)) err-cooldown-active)
    
    ;; Transfer tokens back to staker
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    ;; Remove staker info
    (map-delete staker-info { staker: tx-sender })
    
    ;; Update total staked
    (var-set total-staked (- (var-get total-staked) amount))
    
    (ok amount)
  )
)

;; Tip a filmmaker directly
(define-public (tip-filmmaker (filmmaker principal) (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer tip
    (try! (stx-transfer? amount tx-sender filmmaker))
    
    ;; Update tip tracking
    (let
      ((current-tips (get total-tips (get-filmmaker-tips filmmaker))))
      (map-set filmmaker-tips
        { filmmaker: filmmaker }
        { total-tips: (+ current-tips amount) }
      )
    )
    
    (ok true)
  )
)

;; Admin function to deactivate a film
(define-public (deactivate-film (film-id uint))
  (let
    (
      (film (unwrap! (get-film film-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set films
      { film-id: film-id }
      (merge film { is-active: false })
    )
    
    (ok true)
  )
)

;; Admin function to reactivate a film
(define-public (reactivate-film (film-id uint))
  (let
    (
      (film (unwrap! (get-film film-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set films
      { film-id: film-id }
      (merge film { is-active: true })
    )
    
    (ok true)
  )
)

;; Admin function to withdraw platform fees
(define-public (withdraw-treasury (amount uint))
  (let
    (
      (treasury-balance (var-get platform-treasury))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount treasury-balance) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (var-set platform-treasury (- treasury-balance amount))
    
    (ok true)
  )
)

