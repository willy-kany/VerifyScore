# VerifyScore

A Clarity smart contract for managing KYC (Know Your Customer) provider reputation on the Stacks blockchain. VerifyScore measures verification accuracy, regulatory compliance, and false positive rates with audited baseline comparisons and score locking functionality.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

VerifyScore provides a decentralized reputation system for KYC providers, enabling transparent tracking and comparison of provider performance metrics against industry baselines. The contract supports multi-party auditing, score locking mechanisms for audit periods, and comprehensive historical tracking.

### Key Metrics Tracked

- **Verification Accuracy**: Measures the success rate of identity verifications
- **Regulatory Compliance**: Tracks adherence to regulatory requirements
- **False Positive Rate**: Monitors incorrectly flagged legitimate identities

## Features

### Provider Management
- Register and manage KYC providers with unique identifiers
- Activate and deactivate providers as needed
- Track provider registration timestamps

### Reputation Scoring
- Real-time calculation of accuracy, compliance, and false positive scores
- Scores expressed in basis points (10000 = 100%) for precision
- Weighted composite score calculation (40% accuracy, 35% compliance, 25% false positive performance)
- Individual and batch score updates

### Baseline Comparisons
- Configurable industry baseline standards
- Default baselines: 95% accuracy, 98% compliance, 2% false positive rate
- Automatic comparison against baselines with status indicators
- Differential calculations showing deviation from baselines

### Score Locking
- Lock provider scores during audit periods
- Configurable lock duration based on block height
- Lock reason documentation
- Owner override capability for emergency unlocks

### Auditing System
- Authorized auditor management
- Comprehensive audit records with timestamps
- Historical score snapshots at audit time
- Baseline comparison documentation per audit

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Score Precision | Basis Points (0-10000) |
| Default Accuracy Baseline | 9500 (95%) |
| Default Compliance Baseline | 9800 (98%) |
| Default False Positive Baseline | 200 (2%) |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller lacks required permissions |
| u101 | ERR_NOT_FOUND | Requested resource does not exist |
| u102 | ERR_ALREADY_EXISTS | Resource already exists |
| u103 | ERR_INVALID_INPUT | Invalid input parameters |
| u104 | ERR_SCORE_LOCKED | Provider scores are locked |
| u105 | ERR_NOT_REGISTERED | Provider is not registered |
| u106 | ERR_INVALID_SCORE | Score value is invalid |
| u107 | ERR_LOCK_NOT_EXPIRED | Score lock has not expired |
| u108 | ERR_ALREADY_AUDITOR | Address is already an auditor |
| u109 | ERR_NOT_AUDITOR | Address is not an auditor |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/VerifyScore.git
cd VerifyScore
```

2. Install dependencies:
```bash
cd VerifyScore_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

Or using npm:
```bash
npm test
```

## Usage

### Basic Examples

#### Register a KYC Provider

```clarity
;; Contract owner registers a new provider
(contract-call? .VerifyScore register-provider 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 "Acme KYC Services")
```

#### Record Verification Results

```clarity
;; Record a successful verification
(contract-call? .VerifyScore record-verification 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 true)

;; Record a failed verification
(contract-call? .VerifyScore record-verification 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 false)
```

#### Record Compliance Check

```clarity
;; Record a passed compliance check
(contract-call? .VerifyScore record-compliance-check 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 true)
```

#### Record False Positive

```clarity
;; Record a false positive incident
(contract-call? .VerifyScore record-false-positive 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Batch Update Scores

```clarity
;; Batch update: 100 verifications, 95 successful, 50 compliance checks, 49 passed, 3 false positives
(contract-call? .VerifyScore batch-update-scores
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u100  ;; total verifications
    u95   ;; successful verifications
    u50   ;; compliance checks
    u49   ;; compliance passes
    u3)   ;; false positives
```

#### Lock Scores for Audit

```clarity
;; Lock scores for 1000 blocks with a reason
(contract-call? .VerifyScore lock-scores
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u1000
    "Annual compliance audit")
```

#### Query Provider Information

```clarity
;; Get provider details
(contract-call? .VerifyScore get-provider 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get provider scores
(contract-call? .VerifyScore get-provider-scores 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get composite reputation score
(contract-call? .VerifyScore get-composite-score 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Check if provider meets all baselines
(contract-call? .VerifyScore meets-all-baselines 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions

### Administrative Functions (Owner Only)

| Function | Description | Parameters |
|----------|-------------|------------|
| `register-provider` | Register a new KYC provider | `provider: principal, name: string-ascii 64` |
| `add-auditor` | Add an authorized auditor | `auditor: principal` |
| `remove-auditor` | Remove an auditor | `auditor: principal` |
| `update-baselines` | Update industry baseline scores | `accuracy: uint, compliance: uint, false-positive: uint` |
| `deactivate-provider` | Deactivate a provider | `provider: principal` |
| `reactivate-provider` | Reactivate a provider | `provider: principal` |

### Score Management Functions (Owner/Auditor)

| Function | Description | Parameters |
|----------|-------------|------------|
| `record-verification` | Record a verification result | `provider: principal, was-successful: bool` |
| `record-compliance-check` | Record a compliance check result | `provider: principal, passed: bool` |
| `record-false-positive` | Record a false positive incident | `provider: principal` |
| `batch-update-scores` | Batch update multiple score metrics | `provider: principal, verifications: uint, successful: uint, comp-checks: uint, comp-passes: uint, false-pos: uint` |

### Score Locking Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `lock-scores` | Lock provider scores for audit | `provider: principal, duration: uint, reason: string-ascii 128` |
| `unlock-scores` | Unlock provider scores | `provider: principal` |

### Auditing Functions (Auditor Only)

| Function | Description | Parameters |
|----------|-------------|------------|
| `create-audit-record` | Create an audit record with baseline comparison | `provider: principal, notes: string-ascii 256` |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-provider` | Get provider information | Provider metadata or none |
| `get-provider-scores` | Get provider score details | Score data or none |
| `get-score-lock` | Get score lock information | Lock data or none |
| `are-scores-locked` | Check if scores are currently locked | bool |
| `get-baselines` | Get current baseline values | Baseline tuple |
| `get-baseline-comparison` | Get provider's baseline comparison | Comparison data or none |
| `get-composite-score` | Get weighted composite reputation score | uint or none |
| `get-audit-record` | Get specific audit record | Audit data or none |
| `get-audit-count` | Get provider's total audit count | uint |
| `check-is-auditor` | Check if address is an auditor | bool |
| `get-provider-count` | Get total registered providers | uint |
| `meets-all-baselines` | Check if provider meets all baselines | bool |

## Deployment

### Local Development (Devnet)

1. Start a local Stacks node:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Configure `settings/Mainnet.toml` with appropriate settings
3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

### Post-Deployment Setup

After deployment, the contract owner should:

1. Add authorized auditors:
```clarity
(contract-call? .VerifyScore add-auditor 'AUDITOR_ADDRESS)
```

2. Optionally adjust baseline values:
```clarity
(contract-call? .VerifyScore update-baselines u9500 u9800 u200)
```

3. Register initial KYC providers:
```clarity
(contract-call? .VerifyScore register-provider 'PROVIDER_ADDRESS "Provider Name")
```

## Security Notes

### Access Control

- **Contract Owner**: The deploying address has exclusive administrative privileges including provider registration, auditor management, and baseline updates.
- **Auditors**: Authorized addresses can record scores and create audit records but cannot modify administrative settings.
- **Score Locking**: Prevents score manipulation during audit periods. Only the owner can override lock expiration.

### Important Considerations

1. **Immutable Owner**: The contract owner is set at deployment and cannot be changed. Ensure the deploying wallet is properly secured.

2. **Basis Points Precision**: All scores use basis points (0-10000) for precision. Ensure input values respect these bounds.

3. **Block Height Dependencies**: Score locks use block height for timing. Be aware that block times on Stacks average approximately 10 minutes.

4. **Input Validation**: The contract validates that successful verifications cannot exceed total verifications, and similar logical constraints.

5. **No Score Deletion**: Historical audit records are permanent and cannot be modified or deleted, ensuring audit trail integrity.

6. **Auditor Trust**: Auditors have significant power to modify scores. Only add trusted addresses as auditors.

### Recommended Security Practices

- Use a multisig wallet for the contract owner address in production
- Regularly audit the list of authorized auditors
- Monitor baseline changes and their impact on provider statuses
- Implement off-chain monitoring for unusual score changes
- Consider time-locks for critical administrative operations

## License

This project is licensed under the MIT License. See the LICENSE file for details.
