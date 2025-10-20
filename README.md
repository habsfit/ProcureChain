# ProcureChain

A decentralized procurement invoicing system built on the Stacks blockchain that provides budget tracking, approval workflows, and comprehensive spend analytics for enterprise procurement management.

## Overview

ProcureChain is a smart contract solution designed to modernize procurement processes by leveraging blockchain technology. It enables organizations to manage invoices, track departmental budgets, implement approval workflows, and gain insights into spending patterns with complete transparency and immutability.

## Features

### Department Management
- Create and manage multiple departments with individual budgets
- Assign department managers with approval authority
- Track budget utilization and spending in real-time
- Deactivate departments when needed
- Dynamic budget adjustments by contract owner

### Invoice Management
- Create invoices with vendor details, amounts, and descriptions
- Automated budget validation before invoice creation
- Multi-stage invoice lifecycle: Pending, Approved, Rejected, Paid
- Timestamp tracking for creation, approval, and payment events
- Prevents budget overruns by checking available funds

### Approval Workflows
- Role-based access control for invoice approvals
- Designated managers can approve or reject invoices
- Only pending invoices can be approved or rejected
- Audit trail with approver identity and timestamp

### Spend Analytics
- Track total spending by vendor across all departments
- Monitor department-specific vendor spending
- Calculate budget utilization rates
- Invoice count tracking per vendor
- Available budget calculations

### Security Features
- Contract owner authorization for critical operations
- Manager approval system with granular permissions
- Status-based validation for state transitions
- Budget boundary enforcement
- Comprehensive error handling

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **License**: Not specified

### Contract Architecture

#### Data Structures

**Departments Map**
```clarity
{
  department-id: uint,
  name: string-ascii 50,
  total-budget: uint,
  spent-amount: uint,
  manager: principal,
  active: bool
}
```

**Invoices Map**
```clarity
{
  invoice-id: uint,
  vendor: string-ascii 100,
  department-id: uint,
  amount: uint,
  description: string-ascii 200,
  status: uint,
  created-by: principal,
  created-at: uint,
  approved-by: optional principal,
  approved-at: optional uint,
  paid-at: optional uint
}
```

**Vendor Spend Tracking**
```clarity
{
  vendor: string-ascii 100,
  total-spent: uint,
  invoice-count: uint
}
```

#### Status Codes

| Status | Code | Description |
|--------|------|-------------|
| PENDING | 0 | Invoice awaiting approval |
| APPROVED | 1 | Invoice approved by manager |
| REJECTED | 2 | Invoice rejected by manager |
| PAID | 3 | Invoice marked as paid |

#### Error Codes

| Error | Code | Description |
|-------|------|-------------|
| ERR-NOT-AUTHORIZED | 100 | Caller lacks required permissions |
| ERR-INVOICE-NOT-FOUND | 101 | Invoice ID does not exist |
| ERR-INVOICE-ALREADY-EXISTS | 102 | Invoice ID already in use |
| ERR-INVALID-AMOUNT | 103 | Amount must be greater than zero |
| ERR-INSUFFICIENT-BUDGET | 104 | Department budget exceeded |
| ERR-ALREADY-APPROVED | 105 | Invoice already approved |
| ERR-ALREADY-REJECTED | 106 | Invoice already rejected |
| ERR-BUDGET-NOT-FOUND | 107 | Budget entry not found |
| ERR-INVALID-STATUS | 108 | Invalid status for operation |
| ERR-DEPARTMENT-NOT-FOUND | 109 | Department ID does not exist |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16.0.0 or higher (for development tools)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ProcureChain
```

2. Navigate to the contract directory:
```bash
cd ProcureChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### Creating a Department

```clarity
;; Create a new department with a budget of 1,000,000 microSTX
(contract-call? .ProcureChain create-department
  "Engineering"
  u1000000
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Creating an Invoice

```clarity
;; Create an invoice for $5,000 worth of services
(contract-call? .ProcureChain create-invoice
  "Acme Corp"
  u1
  u5000
  "Cloud infrastructure services - Q1 2024")
```

### Approving an Invoice

```clarity
;; Approve invoice #1 (must be called by an approved manager)
(contract-call? .ProcureChain approve-invoice u1)
```

### Rejecting an Invoice

```clarity
;; Reject invoice #2 (must be called by an approved manager)
(contract-call? .ProcureChain reject-invoice u2)
```

### Marking Invoice as Paid

```clarity
;; Mark invoice #1 as paid (only contract owner)
(contract-call? .ProcureChain mark-invoice-paid u1)
```

### Updating Department Budget

```clarity
;; Increase department budget to 2,000,000 microSTX
(contract-call? .ProcureChain update-department-budget u1 u2000000)
```

### Managing Approved Managers

```clarity
;; Add a new manager
(contract-call? .ProcureChain set-manager-approval
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  true)

;; Remove manager approval
(contract-call? .ProcureChain set-manager-approval
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  false)
```

### Querying Data

```clarity
;; Get invoice details
(contract-call? .ProcureChain get-invoice u1)

;; Get department information
(contract-call? .ProcureChain get-department u1)

;; Get department budget status with analytics
(contract-call? .ProcureChain get-department-budget-status u1)

;; Get vendor spend analytics
(contract-call? .ProcureChain get-vendor-spend "Acme Corp")

;; Check if an address is an approved manager
(contract-call? .ProcureChain is-approved-manager
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Public Functions

#### create-department
Creates a new department with budget allocation.

**Parameters:**
- `name` (string-ascii 50): Department name
- `total-budget` (uint): Total budget in microSTX
- `manager` (principal): Department manager address

**Returns:** `(response uint uint)` - New department ID on success

**Authorization:** Contract owner only

**Errors:**
- ERR-NOT-AUTHORIZED: Caller is not contract owner
- ERR-INVALID-AMOUNT: Budget must be greater than zero

---

#### update-department-budget
Updates the total budget for an existing department.

**Parameters:**
- `department-id` (uint): Department identifier
- `new-budget` (uint): New total budget amount

**Returns:** `(response bool uint)` - True on success

**Authorization:** Contract owner only

**Errors:**
- ERR-NOT-AUTHORIZED: Caller is not contract owner
- ERR-DEPARTMENT-NOT-FOUND: Invalid department ID
- ERR-INVALID-AMOUNT: Budget must be greater than zero

---

#### create-invoice
Creates a new invoice for a department.

**Parameters:**
- `vendor` (string-ascii 100): Vendor name
- `department-id` (uint): Department to charge
- `amount` (uint): Invoice amount in microSTX
- `description` (string-ascii 200): Invoice description

**Returns:** `(response uint uint)` - New invoice ID on success

**Authorization:** Any user (tracked via tx-sender)

**Errors:**
- ERR-INVALID-AMOUNT: Amount must be greater than zero
- ERR-DEPARTMENT-NOT-FOUND: Invalid or inactive department
- ERR-INSUFFICIENT-BUDGET: Department lacks available budget

---

#### approve-invoice
Approves a pending invoice.

**Parameters:**
- `invoice-id` (uint): Invoice to approve

**Returns:** `(response bool uint)` - True on success

**Authorization:** Approved managers only

**Errors:**
- ERR-NOT-AUTHORIZED: Caller is not an approved manager
- ERR-INVOICE-NOT-FOUND: Invalid invoice ID
- ERR-INVALID-STATUS: Invoice is not pending

---

#### reject-invoice
Rejects a pending invoice.

**Parameters:**
- `invoice-id` (uint): Invoice to reject

**Returns:** `(response bool uint)` - True on success

**Authorization:** Approved managers only

**Errors:**
- ERR-NOT-AUTHORIZED: Caller is not an approved manager
- ERR-INVOICE-NOT-FOUND: Invalid invoice ID
- ERR-INVALID-STATUS: Invoice is not pending

---

#### mark-invoice-paid
Marks an approved invoice as paid and updates all spending analytics.

**Parameters:**
- `invoice-id` (uint): Invoice to mark as paid

**Returns:** `(response bool uint)` - True on success

**Authorization:** Contract owner only

**Effects:**
- Updates invoice status to PAID
- Increments department spent amount
- Updates vendor spend tracking
- Updates department-vendor spend tracking

**Errors:**
- ERR-NOT-AUTHORIZED: Caller is not contract owner
- ERR-INVOICE-NOT-FOUND: Invalid invoice ID
- ERR-INVALID-STATUS: Invoice is not approved

---

#### set-manager-approval
Grants or revokes manager approval privileges.

**Parameters:**
- `manager` (principal): Manager address
- `approved` (bool): Approval status

**Returns:** `(response bool uint)` - True on success

**Authorization:** Contract owner only

**Errors:**
- ERR-NOT-AUTHORIZED: Caller is not contract owner

---

#### deactivate-department
Deactivates a department, preventing new invoice creation.

**Parameters:**
- `department-id` (uint): Department to deactivate

**Returns:** `(response bool uint)` - True on success

**Authorization:** Contract owner only

**Errors:**
- ERR-NOT-AUTHORIZED: Caller is not contract owner
- ERR-DEPARTMENT-NOT-FOUND: Invalid department ID

---

### Read-Only Functions

#### get-invoice
Retrieves invoice details.

**Parameters:**
- `invoice-id` (uint): Invoice identifier

**Returns:** `(response (optional invoice-data) uint)`

---

#### get-department
Retrieves department details.

**Parameters:**
- `department-id` (uint): Department identifier

**Returns:** `(response (optional department-data) uint)`

---

#### get-department-budget-status
Calculates department budget analytics.

**Parameters:**
- `department-id` (uint): Department identifier

**Returns:** `(response budget-status uint)`

**Response includes:**
- `total-budget`: Total allocated budget
- `spent-amount`: Amount already spent
- `available-budget`: Remaining budget
- `utilization-rate`: Percentage of budget used (0-100)

---

#### get-vendor-spend
Retrieves vendor spending analytics across all departments.

**Parameters:**
- `vendor` (string-ascii 100): Vendor name

**Returns:** `(response (optional vendor-spend-data) uint)`

**Data includes:**
- `total-spent`: Total amount paid to vendor
- `invoice-count`: Number of invoices processed

---

#### get-department-vendor-spend
Retrieves spending for a specific vendor within a department.

**Parameters:**
- `department-id` (uint): Department identifier
- `vendor` (string-ascii 100): Vendor name

**Returns:** `(response (optional spend-data) uint)`

---

#### is-approved-manager
Checks if an address has manager approval.

**Parameters:**
- `manager` (principal): Address to check

**Returns:** `(response bool uint)`

---

#### get-invoice-nonce
Returns the current invoice ID counter.

**Returns:** `(response uint uint)`

---

#### get-department-nonce
Returns the current department ID counter.

**Returns:** `(response uint uint)`

---

#### get-contract-owner
Returns the contract owner address.

**Returns:** `(response principal uint)`

---

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .ProcureChain get-contract-owner)
```

3. Run tests:
```bash
clarinet test
```

### Testnet Deployment

1. Configure your Testnet settings in `settings/Testnet.toml`

2. Check your deployment configuration:
```bash
clarinet deployments generate --testnet
```

3. Deploy to Testnet:
```bash
clarinet deployments apply --testnet
```

4. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production values

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Carefully review the deployment plan

4. Deploy to Mainnet:
```bash
clarinet deployments apply --mainnet
```

5. Verify contract deployment on Stacks Explorer

### Post-Deployment Steps

1. **Initialize Departments**: Create initial departments with appropriate budgets
2. **Set Managers**: Grant approval permissions to department managers
3. **Test Workflow**: Create a test invoice and complete the approval cycle
4. **Monitor**: Set up monitoring for contract interactions
5. **Document**: Record contract address and transaction IDs

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to create departments, update budgets, mark invoices as paid, and manage approved managers
- **Approved Managers**: Can approve or reject invoices but cannot modify budgets or mark invoices as paid
- **General Users**: Can create invoices and query public data

### Best Practices

1. **Budget Management**
   - Regularly review and adjust department budgets
   - Monitor utilization rates to prevent budget exhaustion
   - Set realistic budgets based on historical spending patterns

2. **Manager Administration**
   - Limit the number of approved managers to trusted individuals
   - Regularly audit the list of approved managers
   - Revoke access immediately when personnel changes occur

3. **Invoice Processing**
   - Verify vendor information before creating invoices
   - Include detailed descriptions for audit trails
   - Review pending invoices promptly to maintain workflow efficiency

4. **Operational Security**
   - Protect contract owner private keys with hardware wallets
   - Use multi-signature wallets for high-value operations
   - Maintain offline backups of critical configuration

5. **Data Validation**
   - The contract enforces budget limits automatically
   - All state transitions are validated for correctness
   - Invalid operations fail with descriptive error codes

### Known Limitations

1. **String Lengths**: Vendor names limited to 100 characters, descriptions to 200 characters
2. **Budget Precision**: Uses microSTX (1 STX = 1,000,000 microSTX) for precision
3. **Historical Data**: Blockchain provides immutable audit trail, but analytics are computed on-demand
4. **Department Deactivation**: Deactivation prevents new invoices but doesn't affect existing ones

### Audit Recommendations

Before production deployment, consider:
- Third-party security audit of the smart contract code
- Penetration testing of workflow processes
- Review of access control mechanisms
- Testing of edge cases and error conditions
- Validation of budget calculations and overflow prevention

## Support and Contributing

For issues, questions, or contributions, please refer to the project repository.

## License

Please refer to the LICENSE file in the repository for licensing information.

---

**Version**: 1.0.0
**Last Updated**: 2024
**Blockchain**: Stacks
**Language**: Clarity
