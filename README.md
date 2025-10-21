# Noctivagant - Food Safety Network

A comprehensive farm-to-table tracking system with quality certifications on the Stacks blockchain. Noctivagant provides transparent, immutable supply chain management for food products, integrating IoT data, quality certifications, and economic incentives to ensure food safety and traceability.

## Overview

Noctivagant is a decentralized food safety network that enables complete traceability of food products from farm to consumer. The platform uses blockchain technology to create an immutable record of every step in the supply chain, ensuring transparency, accountability, and food safety.

### Core Capabilities

- **Complete Traceability**: Track food products through every stage of the supply chain
- **Quality Certifications**: Support for multiple certification types (Organic, Non-GMO, Fair Trade, HACCP, Halal, Kosher)
- **IoT Integration**: Real-time temperature and humidity monitoring at checkpoints
- **Reputation System**: Dynamic scoring for supply chain participants
- **Economic Incentives**: Stake-based participation model with quality bonuses
- **Recall Management**: Rapid response system for contaminated products
- **Consumer Feedback**: Direct rating and feedback mechanism

## Architecture

### Smart Contract Design

The Noctivagant smart contract follows a modular architecture with clear separation of concerns:

```
├── Constants & Error Codes
├── Data Structures (Maps)
│   ├── Participants Registry
│   ├── Food Batches
│   ├── Checkpoints
│   ├── Certifications
│   ├── Inspection Reports
│   ├── Consumer Feedback
│   ├── Recalls
│   └── Transfer History
├── Private Helper Functions
├── Public Functions
│   ├── Participant Management
│   ├── Batch Management
│   ├── Certification Management
│   ├── Quality & Inspection
│   ├── Recall Management
│   ├── Batch Lifecycle
│   └── Admin Functions
└── Read-Only Query Functions
```

### Participant Roles

The system supports six distinct roles, each with specific responsibilities and staking requirements:

| Role | Stake Required | Responsibilities |
|------|----------------|------------------|
| Farmer | 10 STX | Create batches, initial production data |
| Processor | 20 STX | Processing and transformation |
| Distributor | 15 STX | Transportation and logistics |
| Retailer | 10 STX | Final sale to consumers |
| Certifier | 50 STX | Issue quality certifications |
| Inspector | Variable | Quality verification and inspections |

### Supply Chain Stages

1. **Farm** - Initial production and harvesting
2. **Processing** - Transformation and packaging
3. **Distribution** - Transportation and logistics
4. **Retail** - Consumer-facing sales
5. **Completed** - Final stage, batch delivered

### Batch Status Types

- **Active** - Currently in supply chain
- **Recalled** - Product recall initiated
- **Completed** - Successfully delivered
- **Contaminated** - Failed quality inspection

## Key Features

### 1. Participant Management

Participants must register with a role-specific stake to ensure accountability:

```clarity
(register-participant (role uint) (stake-amount uint))
```

Participants can increase their stake at any time, and withdraw when no active batches are held.

### 2. Batch Creation & Tracking

Farmers create batches with comprehensive metadata:

```clarity
(create-batch 
    (product-name (string-ascii 100))
    (quantity uint)
    (unit (string-ascii 20))
    (origin-location (string-ascii 100))
    (expiry-date uint))
```

Each batch receives a unique ID and tracks:
- Product details and origin
- Current holder and stage
- Production and expiry dates
- Status and timestamps

### 3. Supply Chain Checkpoints

Participants add IoT-enabled checkpoints at each stage:

```clarity
(add-checkpoint
    (batch-id uint)
    (location (string-ascii 100))
    (temperature int)
    (humidity uint)
    (notes (string-ascii 500)))
```

Temperature compliance is automatically validated against stage-specific thresholds.

### 4. Quality Certifications

Certified entities can issue multiple types of certifications:

```clarity
(issue-certification
    (batch-id uint)
    (cert-type uint)
    (certification-id (string-ascii 100)))
```

Supported certifications:
- **CERT-ORGANIC** (u1) - Organic certification
- **CERT-NON-GMO** (u2) - Non-GMO verification
- **CERT-FAIR-TRADE** (u3) - Fair trade compliance
- **CERT-HALAL** (u4) - Halal certification
- **CERT-KOSHER** (u5) - Kosher certification
- **CERT-HACCP** (u6) - HACCP food safety

Certifications are time-limited (default: 43,200 blocks ≈ 300 days) and can be revoked.

### 5. Quality Inspections

Inspectors submit detailed reports that affect batch status and participant reputation:

```clarity
(submit-inspection-report
    (batch-id uint)
    (passed bool)
    (score uint)
    (findings (string-ascii 1000))
    (samples-tested uint))
```

Failed inspections automatically mark batches as contaminated and penalize the current holder.

### 6. Batch Operations

**Split Batch**: Divide a batch into smaller portions
```clarity
(split-batch
    (original-batch-id uint)
    (split-quantity uint)
    (new-product-name (string-ascii 100)))
```

**Merge Batches**: Combine two compatible batches
```clarity
(merge-batches
    (batch-id-1 uint)
    (batch-id-2 uint)
    (merged-product-name (string-ascii 100)))
```

### 7. Recall Management

Multiple parties can initiate recalls for safety concerns:

```clarity
(initiate-recall
    (batch-id uint)
    (reason (string-ascii 500))
    (affected-parties (list 50 principal)))
```

Recalls automatically update batch status and severely penalize involved participants' reputation scores.

### 8. Consumer Feedback

Consumers can rate and review completed batches:

```clarity
(submit-consumer-feedback
    (batch-id uint)
    (rating uint)
    (comment (string-ascii 500))
    (verified-purchase bool))
```

Ratings (1-5) directly impact producer reputation, creating incentives for quality.

## Reputation System

The contract implements a dynamic reputation scoring system:

### Reputation Adjustments

| Action | Impact |
|--------|--------|
| Verified checkpoint | +2 points |
| Consumer rating (4-5 stars) | +5 points |
| Consumer rating (3 stars) | 0 points |
| Consumer rating (1-2 stars) | -5 points |
| Failed inspection | -20 points |
| Initiated recall (as holder) | -20 points |
| Initiated recall (as producer) | -30 points |
| Violation reported | -25 points |
| Quality bonus claimed | +10 points |

### Trust Score Calculation

Trust scores combine multiple factors:

```
Trust Score = Base Reputation + Completion Bonus + Stake Bonus - Violation Penalty

Where:
- Completion Bonus = (Completed Batches × 5)
- Stake Bonus = 10 (if stake > 50 STX)
- Violation Penalty = Violations × 15
```

## Economic Model

### Staking Mechanism

Participants must stake STX tokens based on their role to ensure economic accountability. Stakes are:
- **Locked** when holding active batches
- **Withdrawable** when no active batches remain
- **Incrementable** at any time

### Quality Bonuses

Producers can claim bonuses for completed batches with certifications:

```
Bonus = (Participant Stake × Certification Count) ÷ 10
```

Bonuses reward participants for maintaining high quality standards throughout the supply chain.

### Platform Fees

A configurable platform fee (default: 1%) can be applied to transactions, managed by the contract owner.

## Temperature Compliance

The system enforces temperature thresholds by supply chain stage:

| Stage | Temperature Range | Use Case |
|-------|-------------------|----------|
| Frozen | -20°C to 0°C | Frozen products |
| Refrigerated | 1°C to 8°C | Chilled products (Distribution) |
| Ambient | -20°C to 25°C | Room temperature products |

Temperatures are stored as integers (Celsius × 10) for precision.

## Query Functions

The contract provides 31 read-only functions for data retrieval:

### Batch Queries
- `get-batch-details` - Complete batch information
- `get-batch-journey-summary` - Supply chain journey overview
- `get-batch-supply-chain-integrity` - Integrity scoring
- `get-batch-age` - Blocks since production
- `is-batch-expired` - Expiry status check
- `verify-batch-authenticity` - Authenticity verification

### Participant Queries
- `get-participant-info` - Complete participant data
- `get-participant-performance` - Performance metrics
- `calculate-participant-trust-score` - Trust score calculation
- `get-participant-reputation` - Current reputation score
- `is-participant-registered` - Registration status

### Certification Queries
- `get-certification` - Specific certification details
- `is-certification-valid` - Validity check
- `has-valid-certification` - Quick validity check
- `check-batch-certifications-status` - All certifications overview

### Supply Chain Queries
- `get-checkpoint-details` - Checkpoint information
- `get-batch-temperature-compliance` - Temperature validation
- `get-transfer-details` - Transfer history
- `can-transfer-batch` - Transfer eligibility check

### Statistics
- `get-platform-stats` - Global platform metrics
- `get-contract-stats` - Contract statistics

## Security Features

### Access Control

Role-based access control ensures only authorized participants can perform specific actions:

- **Farmers** can only create batches
- **Certifiers** must register credentials before issuing certifications
- **Inspectors** can verify checkpoints and submit reports
- **Contract Owner** has emergency powers for quarantine and participant management

### Validation Checks

Every function includes comprehensive validation:
- Participant registration and active status
- Stake amount sufficiency
- Batch status and stage progression
- Temperature compliance
- Certification validity and expiry
- Transfer authorization

### Emergency Controls

Contract owner can execute emergency actions:
- `emergency-batch-quarantine` - Immediately contaminate and recall batches
- `deactivate-participant` - Suspend malicious participants
- `update-platform-fee` - Adjust economic parameters

## Error Codes

The contract uses descriptive error codes for precise debugging:

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Unauthorized action |
| u101 | ERR-ALREADY-EXISTS | Duplicate registration |
| u102 | ERR-NOT-FOUND | Entity not found |
| u103 | ERR-INVALID-STATUS | Invalid status transition |
| u104 | ERR-INVALID-STAGE | Invalid stage progression |
| u105 | ERR-CERTIFICATION-EXPIRED | Expired certification |
| u106 | ERR-INSUFFICIENT-STAKE | Insufficient stake amount |
| u107 | ERR-BATCH-CONTAMINATED | Contaminated batch |
| u108 | ERR-INVALID-RATING | Invalid rating value |
| u109 | ERR-ALREADY-CERTIFIED | Duplicate certification |
| u110 | ERR-NOT-CERTIFIED | Missing certification |
| u111 | ERR-INVALID-TEMPERATURE | Temperature out of range |
| u112 | ERR-INVALID-QUANTITY | Invalid quantity value |
| u113 | ERR-TRANSFER-FAILED | Transfer operation failed |
| u114 | ERR-STAKE-LOCKED | Stake currently locked |

## Use Cases

### Example 1: Organic Apple Supply Chain

1. **Farm Stage**: Farmer creates batch for 1000kg of organic apples
2. **Certification**: Organic certifier issues CERT-ORGANIC
3. **Processing**: Processor receives batch, adds checkpoint with temperature data
4. **Quality Check**: Inspector verifies checkpoint and submits passing report
5. **Distribution**: Distributor transfers to retail stage with refrigerated transport
6. **Retail**: Retailer receives and sells to consumers
7. **Feedback**: Consumers rate product, affecting farmer's reputation
8. **Bonus**: Farmer claims quality bonus for completed certified batch

### Example 2: Product Recall

1. **Detection**: Contamination detected at distribution stage
2. **Inspection**: Inspector submits failing report, batch marked contaminated
3. **Recall**: Distributor initiates recall with affected parties list
4. **Penalties**: Automatic reputation penalties applied to producer and holder
5. **Resolution**: Contract owner resolves recall after corrective actions

### Example 3: Supply Chain Audit

1. **Query**: Consumer scans QR code linked to batch ID
2. **Journey**: System displays complete journey from farm to retail
3. **Certifications**: All valid certifications shown with issuer details
4. **Temperature**: Full temperature compliance history available
5. **Verification**: Checkpoint verification status displayed
6. **Trust**: Producer and holder trust scores visible

## Integration Guide

### Basic Workflow

```clarity
;; 1. Register as a farmer
(contract-call? .noctivagant register-participant ROLE-FARMER u10000000)

;; 2. Create a batch
(contract-call? .noctivagant create-batch 
    "Organic Tomatoes" 
    u500 
    "kg" 
    "Green Valley Farm, California"
    (+ stacks-block-height u4320))

;; 3. Add checkpoint
(contract-call? .noctivagant add-checkpoint
    u0
    "Green Valley Farm - Packing House"
    50
    u65
    "Harvested morning, packaged immediately")

;; 4. Transfer to processor
(contract-call? .noctivagant transfer-batch
    u0
    'SP2PROCESSOR123...
    STAGE-PROCESSING)
```

### Reading Data

```clarity
;; Get batch details
(contract-call? .noctivagant get-batch-details u0)

;; Check integrity
(contract-call? .noctivagant get-batch-supply-chain-integrity u0)

;; Verify certification
(contract-call? .noctivagant is-certification-valid u0 CERT-ORGANIC)

;; Calculate trust score
(contract-call? .noctivagant calculate-participant-trust-score 'SP2FARMER123...)
```

## Gas Optimization

The contract implements several gas optimization strategies:

1. **Efficient Data Structures**: Composite keys for related data
2. **Minimal Storage**: Only essential data stored on-chain
3. **Batch Operations**: Single transactions for complex workflows
4. **Strategic Indexing**: Optimized map lookups
5. **Function Composition**: Reusable private functions

## Testing Strategy

### Unit Tests

Test individual functions in isolation:
- Participant registration with valid/invalid stakes
- Batch creation and validation
- Checkpoint temperature compliance
- Certification issuance and expiry
- Reputation calculations

### Integration Tests

Test complete workflows:
- Full supply chain journey (farm to retail)
- Recall procedures with multiple participants
- Batch split and merge operations
- Consumer feedback impact on reputation

### Edge Cases

Test boundary conditions:
- Maximum string lengths
- Minimum and maximum quantities
- Expired certifications
- Temperature thresholds
- Stake withdrawal with active batches

## Contract Functions Reference

### Public Functions (19 total)

#### Participant Management
- `register-participant(role, stake-amount)` - Register with role and stake
- `increase-stake(additional-amount)` - Add more stake
- `withdraw-stake(amount)` - Withdraw available stake

#### Batch Management
- `create-batch(product-name, quantity, unit, origin-location, expiry-date)` - Create new batch
- `add-checkpoint(batch-id, location, temperature, humidity, notes)` - Add checkpoint
- `transfer-batch(batch-id, new-holder, new-stage)` - Transfer to next stage

#### Certification
- `register-certifier(cert-type, accreditation-body, license-number, expiry-blocks)` - Register certification credentials
- `issue-certification(batch-id, cert-type, certification-id)` - Issue certificate
- `revoke-certification(batch-id, cert-type)` - Revoke certificate

#### Quality & Inspection
- `submit-inspection-report(batch-id, passed, score, findings, samples-tested)` - Inspector report
- `submit-consumer-feedback(batch-id, rating, comment, verified-purchase)` - Consumer review

#### Recall Management
- `initiate-recall(batch-id, reason, affected-parties)` - Start recall
- `resolve-recall(batch-id)` - Mark recall resolved

#### Batch Lifecycle
- `split-batch(original-batch-id, split-quantity, new-product-name)` - Split batch
- `merge-batches(batch-id-1, batch-id-2, merged-product-name)` - Merge batches

#### Verification
- `verify-checkpoint(batch-id, checkpoint-id)` - Inspector verification

#### Admin
- `update-platform-fee(new-fee)` - Update fee (owner only)
- `deactivate-participant(participant)` - Deactivate user (owner only)
- `emergency-batch-quarantine(batch-id, reason)` - Emergency quarantine (owner only)

### Read-Only Functions (31 total)

See "Query Functions" section for complete listing.

## Ecosystem Impact

### Benefits for Stakeholders

**Consumers**
- Complete product transparency and traceability
- Verified certifications and quality standards
- Direct feedback mechanism to producers
- Confidence in food safety

**Producers**
- Enhanced brand reputation through transparency
- Direct connection to consumers
- Quality-based economic incentives
- Protection against counterfeiting

**Retailers**
- Simplified compliance and auditing
- Reduced liability through verified supply chain
- Enhanced customer trust
- Efficient recall management

**Certifiers**
- Streamlined certification process
- Immutable certification records
- Reduced fraud and duplication
- Enhanced credibility

**Regulators**
- Real-time supply chain visibility
- Rapid recall coordination
- Data-driven compliance monitoring
- Reduced investigation overhead

### Industry Applications

- **Organic Produce**: Track certified organic products with complete chain of custody
- **Seafood**: Combat illegal fishing with verifiable catch data and traceability
- **Pharmaceuticals**: Ensure cold chain compliance for temperature-sensitive medicines
- **Specialty Foods**: Verify authenticity of premium products (wines, cheeses, etc.)
- **Export/Import**: Streamline international trade documentation and compliance
- **Restaurant Chains**: Source verification and quality assurance for ingredients

## Future Enhancements

Potential extensions to the Noctivagant platform:

1. **NFT Integration**: Issue NFTs representing premium certified batches
2. **Oracle Integration**: Automatic IoT sensor data feeds
3. **Multi-Sig Controls**: Shared custody for high-value batches
4. **Insurance Protocols**: Automated claim processing based on quality data
5. **Carbon Footprint**: Track and display environmental impact metrics
6. **Sustainability Scores**: Comprehensive ESG scoring system
7. **Marketplace Integration**: Direct producer-to-consumer sales
8. **Mobile dApp**: Consumer-facing mobile application
9. **API Gateway**: RESTful API for third-party integrations
10. **Analytics Dashboard**: Real-time supply chain insights

## Contract Deployment

Deploy the Noctivagant contract to Stacks testnet or mainnet:

```bash
# Deploy to testnet
clarinet deployments apply --network=testnet

# Deploy to mainnet
clarinet deployments apply --network=mainnet
```

The contract deployer automatically becomes the contract owner with administrative privileges.
