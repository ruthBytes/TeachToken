# TeachToken Smart Contract

A decentralized micropayment platform for online educators and course instructors built on the Stacks blockchain using Clarity.

## Overview

TeachToken enables educators to create and monetize courses directly on the blockchain, allowing students to enroll through secure, instant STX payments. The platform automatically handles payment distribution with a small platform fee.

## Features

- **Educator Registration**: Simple onboarding for course creators
- **Course Management**: Create, price, and deactivate courses
- **Instant Payments**: Direct STX transfers with automatic fee splitting
- **Enrollment Tracking**: Prevent duplicate enrollments and track course metrics
- **Transparent Fees**: 2% platform fee, 98% directly to educators
- **Decentralized**: No intermediaries, trustless transactions

## Contract Functions

### Public Functions (Transactions)

#### `register-educator`
Registers the caller as an educator on the platform.

```clarity
(contract-call? .teach-token register-educator)
```

**Returns**: `(ok true)`

---

#### `create-course`
Creates a new course as a registered educator.

```clarity
(contract-call? .teach-token create-course "Blockchain 101" u1000000)
```

**Parameters**:
- `title` (string-ascii 100): Course title
- `price` (uint): Price in microSTX (1 STX = 1,000,000 microSTX)

**Returns**: `(ok course-id)` - The newly created course ID

**Errors**:
- `err-invalid-amount` (u103): Price must be greater than 0
- `err-not-found` (u101): Caller is not a registered educator

---

#### `enroll-in-course`
Enrolls a student in a course and processes payment.

```clarity
(contract-call? .teach-token enroll-in-course 'SP2... u0)
```

**Parameters**:
- `educator` (principal): The educator's wallet address
- `course-id` (uint): The course identifier

**Returns**: `(ok true)`

**Payment Distribution**:
- 98% → Educator (instantly)
- 2% → Platform fee reserve

**Errors**:
- `err-not-found` (u101): Course doesn't exist or is inactive
- `err-already-enrolled` (u104): Student already enrolled in this course
- `err-insufficient-balance` (u102): Insufficient STX balance

---

#### `deactivate-course`
Deactivates a course (no new enrollments allowed).

```clarity
(contract-call? .teach-token deactivate-course u0)
```

**Parameters**:
- `course-id` (uint): Your course ID to deactivate

**Returns**: `(ok true)`

---

#### `withdraw-platform-fees`
**Owner only** - Withdraws accumulated platform fees.

```clarity
(contract-call? .teach-token withdraw-platform-fees u500000)
```

**Parameters**:
- `amount` (uint): Amount in microSTX to withdraw

**Returns**: `(ok true)`

**Errors**:
- `err-owner-only` (u100): Only contract owner can call
- `err-insufficient-balance` (u102): Requested amount exceeds balance

---

### Read-Only Functions (Queries)

#### `get-educator`
Retrieves educator profile information.

```clarity
(contract-call? .teach-token get-educator 'SP2...)
```

**Returns**:
```clarity
(optional {
  total-earned: uint,
  course-count: uint,
  active: bool
})
```

---

#### `get-course`
Retrieves course details.

```clarity
(contract-call? .teach-token get-course 'SP2... u0)
```

**Returns**:
```clarity
(optional {
  title: (string-ascii 100),
  price: uint,
  enrolled: uint,
  active: bool
})
```

---

#### `is-enrolled`
Checks if a student is enrolled in a specific course.

```clarity
(contract-call? .teach-token is-enrolled 'SP3... 'SP2... u0)
```

**Returns**: `true` or `false`

---

#### `get-enrollment`
Retrieves enrollment details.

```clarity
(contract-call? .teach-token get-enrollment 'SP3... 'SP2... u0)
```

**Returns**:
```clarity
(optional {
  enrolled-at: uint,  ;; Block height
  paid: uint          ;; Amount paid
})
```

---

#### `get-platform-balance`
Gets current platform fee balance.

```clarity
(contract-call? .teach-token get-platform-balance)
```

**Returns**: `(ok uint)` - Balance in microSTX

---

#### `get-next-course-id`
Gets the next course ID for an educator.

```clarity
(contract-call? .teach-token get-next-course-id 'SP2...)
```

**Returns**: `uint` - Next available course ID

---

## Usage Examples

### For Educators

**1. Register as an educator:**
```clarity
(contract-call? .teach-token register-educator)
```

**2. Create your first course:**
```clarity
;; Create a course priced at 10 STX
(contract-call? .teach-token create-course "Smart Contract Development" u10000000)
;; Returns: (ok u0) - your first course ID is 0
```

**3. Check your earnings:**
```clarity
(contract-call? .teach-token get-educator tx-sender)
```

**4. Deactivate a course:**
```clarity
(contract-call? .teach-token deactivate-course u0)
```

---

### For Students

**1. Browse available courses:**
```clarity
;; Check a specific course
(contract-call? .teach-token get-course 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u0)
```

**2. Enroll and pay:**
```clarity
(contract-call? .teach-token enroll-in-course 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u0)
```

**3. Verify enrollment:**
```clarity
(contract-call? .teach-token is-enrolled tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u0)
```

---

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Function restricted to contract owner |
| u101 | `err-not-found` | Resource not found (educator/course) |
| u102 | `err-insufficient-balance` | Insufficient STX balance |
| u103 | `err-invalid-amount` | Invalid amount (must be > 0) |
| u104 | `err-already-enrolled` | Student already enrolled in course |

---

## Fee Structure

- **Platform Fee**: 2% (200 basis points)
- **Educator Earnings**: 98% of course price
- **Fee Calculation**: Automatic on each enrollment

**Example**:
- Course Price: 10 STX (10,000,000 microSTX)
- Platform Fee: 0.2 STX (200,000 microSTX)
- Educator Receives: 9.8 STX (9,800,000 microSTX)

---

## Deployment

### Prerequisites
- Clarinet installed
- Stacks wallet with testnet/mainnet STX

### Deploy Steps

1. **Clone and setup:**
```bash
git clone <repository>
cd teachtoken
clarinet check
```

2. **Test locally:**
```bash
clarinet test
clarinet console
```

3. **Deploy to testnet:**
```bash
clarinet deploy --testnet
```

4. **Deploy to mainnet:**
```bash
clarinet deploy --mainnet
```

---

## Security Considerations

- ✅ Prevents duplicate enrollments
- ✅ Validates course existence and active status
- ✅ Requires sufficient balance before transfer
- ✅ Owner-only administrative functions
- ✅ Immutable payment history on-chain
- ✅ No centralized control over educator funds

---

## Development Roadmap

**Phase 1** (Current):
- ✅ Basic course creation and enrollment
- ✅ Direct payments to educators
- ✅ Platform fee collection

**Phase 2** (Planned):
- Course categories and tags
- Student reviews and ratings
- Refund mechanism (time-based)
- Bulk enrollment discounts

**Phase 3** (Future):
- NFT certificates for course completion
- Revenue sharing for course collaborators
- Subscription-based course access
- Integration with content storage (IPFS/Gaia)

---

## Contributing

Contributions are welcome! Please submit pull requests or open issues for bugs and feature requests.

---

## Support

For questions or support:
- Open an issue on GitHub

---

## Disclaimer

This smart contract is provided as-is. Users should conduct their own security audits before deploying to mainnet or handling significant value.