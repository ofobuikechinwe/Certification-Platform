# Professional Credentials Registry Smart Contract

## Overview

The Professional Credentials Registry is a blockchain-based credential verification platform built on the Stacks blockchain using Clarity smart contract language. This system enables trusted validation of educational qualifications, employment history, and professional certifications through a decentralized, tamper-proof registry.

## Purpose

This smart contract creates a transparent and verifiable system for background verification in hiring and recruitment processes. Users can add credentials to their decentralized profiles, and authorized organizations can verify these credentials, creating an immutable record of professional achievements.

## Key Features

### Core Functionality

- **Decentralized Profile Management**: Users can create and maintain their professional profiles on-chain
- **Multi-Type Credential Support**: Handles three types of credentials:
  - Academic credentials (degrees, diplomas)
  - Employment history records
  - Professional certifications and skills
- **Authorized Verification**: Only approved organizations can verify credentials they issued
- **Tamper-Proof Records**: All credentials and verifications are permanently stored on the blockchain
- **Revocation Capability**: Issuers can revoke previously granted verifications

### Security Features

- Administrative controls for issuer approval
- Permission-based verification system
- Validation checks for all input parameters
- Expiration tracking for time-sensitive certifications
- Duplicate entry prevention

## Architecture

### Data Structures

#### Credential Issuers
Organizations authorized to verify credentials. Each issuer record contains:
- Unique identifier
- Organization name and domain
- Verification status (approved/unapproved)
- Authorized wallet address

#### Professional Profiles
Individual user profiles containing:
- Display name and contact email
- Optional metadata URL for additional information
- Registration and last modified timestamps

#### Credentials
Three separate registries for different credential types:

**Academic Credentials**
- Institution identifier
- Degree name and major field
- Enrollment start and graduation dates
- Verification status and verifier information
- Supporting documents URL

**Work History Credentials**
- Employer identifier
- Position title and role description
- Start and end dates (optional for current positions)
- Verification status and verifier information
- Supporting documents URL

**Skill Certifications**
- Certification name
- Issuing organization (optional)
- Award and expiration dates
- Verification status and verifier information
- Supporting documents URL

## Usage Guide

### For Users

#### 1. Create Your Profile
```clarity
(create-or-update-profile 
  "John Doe" 
  "john.doe@email.com" 
  (some u"https://profile.example.com/johndoe"))
```

#### 2. Add Educational Credentials
```clarity
(add-academic-credential 
  "STANFORD-CS" 
  "Bachelor of Science" 
  "Computer Science" 
  u1609459200  ; Start date (Unix timestamp)
  u1672531200  ; Graduation date
  (some u"https://docs.example.com/degree.pdf"))
```

#### 3. Add Employment History
```clarity
(add-work-history-credential 
  "TECH-CORP-INC" 
  "Software Engineer" 
  u"Developed scalable web applications using modern frameworks" 
  u1672531200  ; Start date
  (some u1704067200)  ; End date (none for current employment)
  (some u"https://docs.example.com/reference.pdf"))
```

#### 4. Add Professional Certifications
```clarity
(add-skill-certification 
  "AWS Solutions Architect" 
  (some "AWS-CERT") 
  u1672531200  ; Issue date
  (some u1735689600)  ; Expiration date
  (some u"https://docs.example.com/cert.pdf"))
```

### For Organizations

#### 1. Register as a Credential Issuer
```clarity
(register-credential-issuer 
  "STANFORD-CS" 
  "Stanford University Computer Science" 
  "cs.stanford.edu")
```

#### 2. Wait for Administrator Approval
The contract administrator must approve your organization before you can verify credentials.

#### 3. Verify User Credentials
```clarity
(verify-academic-credential 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ; User's wallet
  "EDU-STANFORD-CS-Bachelor" 
  "STANFORD-CS")
```

#### 4. Revoke Verification (if necessary)
```clarity
(revoke-academic-verification 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  "EDU-STANFORD-CS-Bachelor" 
  "STANFORD-CS")
```

### For Contract Administrator

#### Approve Credential Issuers
```clarity
(approve-credential-issuer "STANFORD-CS")
```

## Read-Only Functions

### Query User Profiles
```clarity
(get-professional-profile 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Query Issuer Information
```clarity
(get-issuer-details "STANFORD-CS")
```

### Check Credential Details
```clarity
(get-academic-credential-details 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  "EDU-STANFORD-CS-Bachelor")
```

### Verify Credential Status
```clarity
(is-academic-credential-verified 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  "EDU-STANFORD-CS-Bachelor")
```

### Check Certification Validity
```clarity
(is-certification-valid 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  "SKILL-AWS-CERT-AWS Solutions")
```

### Check Issuer Status
```clarity
(is-verified-issuer "STANFORD-CS")
```

## Error Codes

The contract uses the following error codes:

- `u100` - ERR-ADMINISTRATOR-ONLY: Operation requires administrator privileges
- `u101` - ERR-RECORD-NOT-FOUND: Requested record does not exist
- `u102` - ERR-PERMISSION-DENIED: Caller lacks required permissions
- `u103` - ERR-DUPLICATE-ENTRY: Record already exists
- `u104` - ERR-VALIDATION-FAILED: Input validation failed
- `u105` - ERR-CERTIFICATION-EXPIRED: Certification has expired
- `u106` - ERR-INVALID-PARAMETER: Invalid parameter provided

## Security Considerations

### Access Control
- Only the contract administrator can approve credential issuers
- Only authorized issuer wallets can verify credentials for their organization
- Users can only add credentials to their own profiles
- Verification can only be performed by the organization that issued the credential

### Data Validation
- All string inputs are validated for minimum and maximum lengths
- Date validations ensure logical consistency (start dates before end dates)
- Credential IDs and issuer IDs are validated before use
- Duplicate entries are prevented

### Privacy Considerations
- User wallet addresses are public on the blockchain
- Credential details are publicly readable
- Supporting document URLs should link to appropriately access-controlled resources
- Consider using IPFS or similar decentralized storage for sensitive documents

## Limitations

- Credential IDs are auto-generated and may not be globally unique across all users
- String length limits may restrict detailed descriptions
- No built-in mechanism for updating existing credentials (must revoke and re-add)
- No batch operations for adding or verifying multiple credentials
- Profile metadata URLs are stored on-chain but actual metadata must be hosted separately

## Best Practices

### For Users
1. Create your profile before adding any credentials
2. Use descriptive and accurate information in all fields
3. Store supporting documents on reliable, permanent storage
4. Keep track of your credential identifiers for future reference
5. Regularly check verification status of your credentials

### For Organizations
1. Register with accurate and verifiable organization information
2. Only verify credentials you have actually issued
3. Implement internal processes to validate verification requests
4. Monitor and maintain your organization's verification status
5. Revoke verifications promptly if credentials are found to be invalid

### For Administrators
1. Thoroughly vet organizations before granting approval
2. Establish clear criteria for issuer approval
3. Monitor for suspicious activity or abuse
4. Maintain communication channels with approved issuers
5. Document approval decisions and criteria

## Integration Examples

### Employment Verification Service
Organizations can integrate this contract to automatically verify candidate credentials during the hiring process by querying the blockchain for verified credentials.

### Educational Institution Portal
Universities can create portals that allow alumni to add their credentials and automatically verify them through the smart contract.

### Professional Networking Platforms
Platforms like LinkedIn could integrate with this contract to display verified credentials with blockchain-backed authenticity.

## Deployment

The contract is designed for deployment on the Stacks blockchain. The deploying address becomes the contract administrator with special privileges for approving credential issuers.

### Deployment Steps
1. Compile the Clarity smart contract
2. Deploy to Stacks testnet for testing
3. Test all functions with various scenarios
4. Audit the contract for security vulnerabilities
5. Deploy to Stacks mainnet
6. Document the deployed contract address