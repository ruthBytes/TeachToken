;; TeachToken - Micropayment Service for Online Educators
;; A simple payment system for course instructors on Stacks blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-enrolled (err u104))

;; Platform fee (2% = 200 basis points out of 10000)
(define-constant platform-fee u200)
(define-constant fee-denominator u10000)

;; Data Variables
(define-data-var platform-balance uint u0)

;; Data Maps
;; Store educator profiles
(define-map educators
  principal
  {
    total-earned: uint,
    course-count: uint,
    active: bool
  }
)

;; Store course information
(define-map courses
  {educator: principal, course-id: uint}
  {
    title: (string-ascii 100),
    price: uint,
    enrolled: uint,
    active: bool
  }
)

;; Track student enrollments
(define-map enrollments
  {student: principal, educator: principal, course-id: uint}
  {
    enrolled-at: uint,
    paid: uint
  }
)

;; Track educator's next course ID
(define-map educator-course-counter
  principal
  uint
)

;; Public Functions

;; Register as an educator
(define-public (register-educator)
  (let ((caller tx-sender))
    (ok (map-set educators
      caller
      {
        total-earned: u0,
        course-count: u0,
        active: true
      }
    ))
  )
)

;; Create a new course
(define-public (create-course (title (string-ascii 100)) (price uint))
  (let (
    (educator tx-sender)
    (course-id (default-to u0 (map-get? educator-course-counter educator)))
    (educator-data (unwrap! (map-get? educators educator) err-not-found))
  )
    (asserts! (> price u0) err-invalid-amount)
    (map-set courses
      {educator: educator, course-id: course-id}
      {
        title: title,
        price: price,
        enrolled: u0,
        active: true
      }
    )
    (map-set educator-course-counter educator (+ course-id u1))
    (map-set educators
      educator
      (merge educator-data {course-count: (+ (get course-count educator-data) u1)})
    )
    (ok course-id)
  )
)

;; Enroll in a course and pay
(define-public (enroll-in-course (educator principal) (course-id uint))
  (let (
    (student tx-sender)
    (course (unwrap! (map-get? courses {educator: educator, course-id: course-id}) err-not-found))
    (price (get price course))
    (platform-cut (/ (* price platform-fee) fee-denominator))
    (educator-payment (- price platform-cut))
    (educator-data (unwrap! (map-get? educators educator) err-not-found))
  )
    (asserts! (is-none (map-get? enrollments {student: student, educator: educator, course-id: course-id})) err-already-enrolled)
    (asserts! (get active course) err-not-found)
    
    ;; Transfer payment to educator
    (try! (stx-transfer? educator-payment student educator))
    
    ;; Transfer platform fee to contract
    (try! (stx-transfer? platform-cut student (as-contract tx-sender)))
    
    ;; Update platform balance
    (var-set platform-balance (+ (var-get platform-balance) platform-cut))
    
    ;; Record enrollment
    (map-set enrollments
      {student: student, educator: educator, course-id: course-id}
      {
        enrolled-at: stacks-block-height,
        paid: price
      }
    )
    
    ;; Update course enrollment count
    (map-set courses
      {educator: educator, course-id: course-id}
      (merge course {enrolled: (+ (get enrolled course) u1)})
    )
    
    ;; Update educator earnings
    (map-set educators
      educator
      (merge educator-data {total-earned: (+ (get total-earned educator-data) educator-payment)})
    )
    
    (ok true)
  )
)

;; Deactivate a course
(define-public (deactivate-course (course-id uint))
  (let (
    (educator tx-sender)
    (course (unwrap! (map-get? courses {educator: educator, course-id: course-id}) err-not-found))
  )
    (ok (map-set courses
      {educator: educator, course-id: course-id}
      (merge course {active: false})
    ))
  )
)

;; Owner withdraws platform fees
(define-public (withdraw-platform-fees (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount (var-get platform-balance)) err-insufficient-balance)
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (var-set platform-balance (- (var-get platform-balance) amount))
    (ok true)
  )
)

;; Read-only Functions

;; Get educator info
(define-read-only (get-educator (educator principal))
  (map-get? educators educator)
)

;; Get course info
(define-read-only (get-course (educator principal) (course-id uint))
  (map-get? courses {educator: educator, course-id: course-id})
)

;; Check if student is enrolled
(define-read-only (is-enrolled (student principal) (educator principal) (course-id uint))
  (is-some (map-get? enrollments {student: student, educator: educator, course-id: course-id}))
)

;; Get enrollment details
(define-read-only (get-enrollment (student principal) (educator principal) (course-id uint))
  (map-get? enrollments {student: student, educator: educator, course-id: course-id})
)

;; Get platform balance
(define-read-only (get-platform-balance)
  (ok (var-get platform-balance))
)

;; Get educator's next course ID
(define-read-only (get-next-course-id (educator principal))
  (default-to u0 (map-get? educator-course-counter educator))
)