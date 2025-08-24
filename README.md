# PropertyTax

A decentralized voting system smart contract for property tax assessment appeals on the Stacks blockchain.

## Description

PropertyTax is a Clarity smart contract that enables property owners to submit appeals for their tax assessments and facilitates a decentralized voting mechanism for appeal decisions. The system promotes transparency and community involvement in property tax assessment processes by allowing stakeholders to vote on appeals with a minimum stake requirement.

## Features

- **Property Registration**: Authorized assessors can register properties with owner information and initial assessments
- **Appeal Submission**: Property owners can submit appeals with proposed new assessments and reasoning
- **Decentralized Voting**: Community members can vote on appeals with a minimum 1 STX stake requirement
- **Automatic Finalization**: Appeals are automatically resolved based on voting results after the voting period ends
- **Quorum Requirements**: Minimum 3 votes required for valid appeal resolution
- **Time-based Voting**: 24-hour voting periods (144 blocks assuming 10-minute block times)
- **Assessment Updates**: Approved appeals automatically update property assessments
- **Assessor Management**: Contract owner can authorize/deauthorize assessors

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Voting Period**: 144 blocks (~24 hours)
- **Minimum Voter Stake**: 1,000,000 µSTX (1 STX)
- **Quorum Threshold**: 3 votes minimum

### Contract Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| `VOTING_PERIOD` | 144 blocks | Duration of voting period |
| `MIN_VOTER_STAKE` | 1,000,000 µSTX | Minimum stake required to vote |
| `QUORUM_THRESHOLD` | 3 votes | Minimum votes needed for valid resolution |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a command line tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PropertyTax
```

2. Navigate to the contract directory:
```bash
cd PropertyTax_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Initialize Contract

```clarity
;; Initialize the contract (only contract owner)
(contract-call? .PropertyTax initialize)
```

### Register Property

```clarity
;; Register a new property (authorized assessors only)
(contract-call? .PropertyTax register-property 
  u1                                    ;; property-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM ;; owner
  u500000                               ;; assessed-value (µSTX)
  "123 Main St, Anytown USA")           ;; property-address
```

### Submit Appeal

```clarity
;; Submit an appeal (property owner only)
(contract-call? .PropertyTax submit-appeal
  u1                          ;; property-id
  u400000                     ;; proposed-assessment
  "Property overvalued due to market conditions") ;; reason
```

### Vote on Appeal

```clarity
;; Vote on an appeal (requires minimum stake)
(contract-call? .PropertyTax vote-on-appeal
  u1        ;; appeal-id
  true      ;; vote (true = approve, false = reject)
  u1000000) ;; stake amount
```

### Finalize Appeal

```clarity
;; Finalize appeal after voting period ends
(contract-call? .PropertyTax finalize-appeal u1)
```

## Contract Functions Documentation

### Public Functions

#### `initialize()`
- **Description**: Initializes the contract and sets the contract owner as the first authorized assessor
- **Access**: Contract owner only
- **Returns**: `(ok true)` on success

#### `set-assessor(assessor: principal, authorized: bool)`
- **Description**: Authorizes or deauthorizes an assessor
- **Parameters**:
  - `assessor`: Principal address to modify
  - `authorized`: Boolean authorization status
- **Access**: Contract owner only
- **Returns**: `(ok true)` on success

#### `register-property(property-id: uint, owner: principal, assessed-value: uint, property-address: string-ascii)`
- **Description**: Registers a new property in the system
- **Parameters**:
  - `property-id`: Unique identifier for the property
  - `owner`: Principal address of the property owner
  - `assessed-value`: Initial tax assessment value in µSTX
  - `property-address`: Physical address of the property
- **Access**: Authorized assessors only
- **Returns**: Property ID on success

#### `submit-appeal(property-id: uint, proposed-assessment: uint, reason: string-ascii)`
- **Description**: Submits an appeal for a property tax assessment
- **Parameters**:
  - `property-id`: ID of the property being appealed
  - `proposed-assessment`: Proposed new assessment value
  - `reason`: Explanation for the appeal
- **Access**: Property owner only
- **Returns**: Appeal ID on success

#### `vote-on-appeal(appeal-id: uint, vote: bool, stake: uint)`
- **Description**: Votes on a pending appeal
- **Parameters**:
  - `appeal-id`: ID of the appeal to vote on
  - `vote`: `true` to approve, `false` to reject
  - `stake`: Amount of STX to stake (minimum 1 STX)
- **Access**: Any user with minimum stake
- **Returns**: `(ok true)` on success

#### `finalize-appeal(appeal-id: uint)`
- **Description**: Finalizes an appeal after voting period ends
- **Parameters**:
  - `appeal-id`: ID of the appeal to finalize
- **Access**: Anyone after voting period ends
- **Returns**: Appeal result ("approved" or "rejected")

### Read-Only Functions

#### `get-property(property-id: uint)`
- **Returns**: Property information or `none`

#### `get-appeal(appeal-id: uint)`
- **Returns**: Appeal information or `none`

#### `get-vote(appeal-id: uint, voter: principal)`
- **Returns**: Vote information for a specific voter or `none`

#### `is-assessor(assessor: principal)`
- **Returns**: Boolean indicating if address is authorized assessor

#### `get-next-appeal-id()`
- **Returns**: Next available appeal ID

#### `is-voting-active(appeal-id: uint)`
- **Returns**: Boolean indicating if voting is still active for an appeal

#### `get-appeal-summary(appeal-id: uint)`
- **Returns**: Summary of appeal voting results

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR_UNAUTHORIZED` | Caller lacks required permissions |
| u101 | `ERR_APPEAL_NOT_FOUND` | Appeal does not exist |
| u102 | `ERR_APPEAL_ALREADY_EXISTS` | Property/appeal already exists |
| u103 | `ERR_VOTING_CLOSED` | Voting period has ended |
| u104 | `ERR_ALREADY_VOTED` | User has already voted on this appeal |
| u105 | `ERR_INVALID_PROPERTY_ID` | Property does not exist |
| u106 | `ERR_INSUFFICIENT_STAKE` | Stake amount below minimum requirement |

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contract PropertyTax PropertyTax.clar
```

3. Initialize contract:
```clarity
(contract-call? .PropertyTax initialize)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --devnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy with proper security measures:
```bash
clarinet deployments apply --mainnet
```

## Security Notes

### Access Control
- **Contract Owner**: Can authorize/deauthorize assessors and initialize the contract
- **Authorized Assessors**: Can register new properties
- **Property Owners**: Can only submit appeals for their own properties
- **Voters**: Must stake minimum 1 STX to participate in voting

### Voting Security
- **Stake Requirement**: Prevents spam voting by requiring economic commitment
- **One Vote Per User**: Each address can only vote once per appeal
- **Time Limits**: Voting periods are strictly enforced to prevent manipulation
- **Quorum Requirements**: Ensures sufficient participation for valid decisions

### Data Integrity
- **Immutable Records**: All appeals and votes are permanently recorded
- **Automatic Execution**: Assessment updates are applied automatically when appeals are approved
- **Audit Trail**: Complete history of all property assessments and appeals

### Potential Risks
- **Governance Attacks**: Large stakeholders could potentially influence voting outcomes
- **Front-running**: Voters might adjust votes based on current tallies
- **Oracle Problem**: Initial property assessments depend on off-chain data accuracy

### Best Practices
- Regularly monitor appeal patterns for unusual activity
- Consider implementing additional governance mechanisms for high-value properties
- Ensure assessor authorization is carefully managed
- Implement proper key management for contract owner operations

## Testing

Run the complete test suite:
```bash
npm test
```

Run tests with coverage:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/new-feature`
3. Make changes and add tests
4. Commit changes: `git commit -am 'Add new feature'`
5. Push to branch: `git push origin feature/new-feature`
6. Submit a Pull Request

## License

This project is licensed under the ISC License.