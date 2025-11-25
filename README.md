# BioSeq

IP registry for tokenizing genetic sequences and biotechnology innovation patents on the Stacks blockchain.

## Overview

BioSeq is a decentralized smart contract that enables researchers, institutions, and innovators to register, protect, and monetize their biotechnology intellectual property. The contract manages genetic sequences, patents, and innovations as unique non-fungible tokens (NFTs), providing a transparent and immutable registry for biotechnology IP.

## Features

- **IP Registration**: Register genetic sequences, patents, and biotechnology innovations as NFTs
- **Ownership Management**: Transfer IP ownership with full blockchain verification
- **Licensing System**: Enable and manage licensing terms for registered IP
- **License Marketplace**: Purchase licenses with automated payment distribution
- **Verification System**: Contract-owner verification for authenticity and validity
- **Anti-Duplication**: Prevents registration of duplicate sequence hashes
- **Flexible License Terms**: Configure price, duration, exclusivity, and transferability
- **Revenue Distribution**: Automated platform fee collection and owner payments
- **Status Tracking**: Monitor IP status (active, revoked, transferred)
- **Time-Based Licenses**: Block-height-based license expiration

## Technical Specifications

### Blockchain
- **Platform**: Stacks Blockchain
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Token Standard**: Non-Fungible Token (NFT)

### IP Types

The contract supports three types of intellectual property:

- `ip-type-genetic-sequence` (u1): Genetic sequence data
- `ip-type-patent` (u2): Biotechnology patents
- `ip-type-innovation` (u3): General biotechnology innovations

### Platform Fee

- Default: 2.5% (250 basis points)
- Maximum: 10% (1000 basis points)
- Adjustable by contract owner only

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (optional, for development tools)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BioSeq
```

2. Navigate to the contract directory:
```bash
cd BioSeq_contract
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

5. Start a local development environment:
```bash
clarinet integrate
```

## Usage Examples

### Register a Genetic Sequence

```clarity
(contract-call? .BioSeq register-ip
    u1  ;; IP type: genetic sequence
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; SHA-256 hash
    "ipfs://QmXxx...")  ;; Metadata URI
```

### Enable Licensing

```clarity
(contract-call? .BioSeq enable-licensing
    u1  ;; IP ID
    u1000000  ;; Price: 1 STX (1,000,000 microSTX)
    u144  ;; Duration: ~1 day (144 blocks)
    false  ;; Non-exclusive
    true)  ;; Transferable
```

### Purchase a License

```clarity
(contract-call? .BioSeq purchase-license
    u1  ;; IP ID
    "research")  ;; License type
```

### Transfer IP Ownership

```clarity
(contract-call? .BioSeq transfer-ip
    u1  ;; IP ID
    'ST2XXXX...)  ;; New owner principal
```

### Query IP Details

```clarity
(contract-call? .BioSeq get-ip-details u1)
```

### Check License Validity

```clarity
(contract-call? .BioSeq is-license-valid
    u1  ;; IP ID
    'ST2XXXX...)  ;; Licensee principal
```

## Contract Functions Documentation

### Public Functions

#### register-ip
Registers a new genetic sequence, patent, or innovation as an NFT.

**Parameters:**
- `ip-type` (uint): Type of IP (1=genetic-sequence, 2=patent, 3=innovation)
- `sequence-hash` (buff 32): SHA-256 hash of the genetic sequence or patent data
- `metadata-uri` (string-ascii 256): IPFS or Arweave URI containing detailed metadata

**Returns:** `(response uint uint)` - The new IP ID on success

**Errors:**
- `u101`: IP not found
- `u102`: Sequence hash already registered
- `u108`: Invalid IP type

#### transfer-ip
Transfers ownership of an IP asset to a new owner.

**Parameters:**
- `ip-id` (uint): The IP asset identifier
- `new-owner` (principal): Address of the new owner

**Returns:** `(response bool uint)`

**Errors:**
- `u101`: IP not found
- `u103`: Unauthorized (caller is not the owner)

#### enable-licensing
Enables licensing for an IP asset and sets licensing terms.

**Parameters:**
- `ip-id` (uint): The IP asset identifier
- `price` (uint): License price in microSTX
- `duration` (uint): License duration in blocks
- `exclusive` (bool): Whether the license is exclusive
- `transferable` (bool): Whether the license can be transferred

**Returns:** `(response bool uint)`

**Errors:**
- `u101`: IP not found
- `u103`: Unauthorized
- `u106`: Invalid price (must be greater than 0)

#### purchase-license
Purchases a license for an IP asset.

**Parameters:**
- `ip-id` (uint): The IP asset identifier
- `license-type` (string-ascii 20): Type of license (e.g., "research", "commercial", "derivative")

**Returns:** `(response bool uint)`

**Errors:**
- `u101`: IP not found
- `u104`: Invalid license (licensing not enabled)
- `u109`: License already exists (for exclusive licenses)

#### verify-ip
Verifies an IP asset (contract owner only).

**Parameters:**
- `ip-id` (uint): The IP asset identifier
- `notes` (string-ascii 256): Verification notes

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Owner only
- `u101`: IP not found

#### revoke-ip
Revokes an IP asset and disables licensing.

**Parameters:**
- `ip-id` (uint): The IP asset identifier

**Returns:** `(response bool uint)`

**Errors:**
- `u101`: IP not found
- `u103`: Unauthorized

#### set-platform-fee
Updates the platform fee percentage (contract owner only).

**Parameters:**
- `new-fee` (uint): New fee in basis points (e.g., 250 = 2.5%)

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Owner only
- `u110`: Fee exceeds maximum (10%)

### Read-Only Functions

#### get-ip-details
Returns complete IP registry information for a given IP ID.

**Parameters:**
- `ip-id` (uint): The IP asset identifier

**Returns:** `(optional {...})` - IP metadata including owner, type, hash, URI, status, etc.

#### get-license-terms
Returns licensing terms for an IP asset.

**Parameters:**
- `ip-id` (uint): The IP asset identifier

**Returns:** `(optional {...})` - License terms including price, duration, exclusivity, transferability

#### get-active-license
Returns active license information for a specific licensee.

**Parameters:**
- `ip-id` (uint): The IP asset identifier
- `licensee` (principal): The licensee address

**Returns:** `(optional {...})` - License grant date, expiry block, and type

#### is-license-valid
Checks if a license is currently valid (not expired).

**Parameters:**
- `ip-id` (uint): The IP asset identifier
- `licensee` (principal): The licensee address

**Returns:** `bool` - True if license is valid, false otherwise

#### get-verification-status
Returns verification status for an IP asset.

**Parameters:**
- `ip-id` (uint): The IP asset identifier

**Returns:** `(optional {...})` - Verification status, verifier, date, and notes

#### get-ip-owner
Returns the current owner of an IP asset.

**Parameters:**
- `ip-id` (uint): The IP asset identifier

**Returns:** `(response (optional principal) uint)`

#### get-next-ip-id
Returns the next available IP ID.

**Returns:** `(response uint uint)`

#### get-platform-fee
Returns the current platform fee percentage.

**Returns:** `(response uint uint)`

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet in Clarinet:
```bash
clarinet accounts
```

2. Update the testnet configuration in `settings/Testnet.toml`

3. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production settings

2. Ensure adequate STX balance for deployment fees

3. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

4. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment

After deployment, consider:
- Verifying contract code on the explorer
- Setting appropriate platform fees
- Establishing verification procedures
- Creating documentation for users
- Setting up monitoring and analytics

## Security Notes

### Best Practices

1. **Hash Verification**: Always verify sequence hash uniqueness before registration
2. **Ownership Checks**: All ownership-dependent functions validate the caller
3. **Payment Security**: License purchases use atomic STX transfers
4. **Access Control**: Administrative functions restricted to contract owner
5. **License Validation**: Check license expiry before granting access to IP

### Known Limitations

1. **Hash Collision**: The `get-ip-by-hash` helper function has limited iteration (only checks first 10 IDs). For production use, consider implementing a more robust hash lookup mechanism.

2. **License Revocation**: Once purchased, licenses cannot be revoked before expiry. Ensure appropriate duration settings.

3. **Exclusive Licenses**: The contract checks for existing licenses but does not prevent multiple exclusive licenses from different licensees.

### Recommendations

- Conduct a professional security audit before mainnet deployment
- Implement comprehensive test coverage
- Use secure hash generation for sequence data (SHA-256 minimum)
- Store detailed metadata on decentralized storage (IPFS, Arweave)
- Implement access control for sensitive genetic data off-chain
- Consider implementing upgradability patterns for future enhancements
- Monitor contract events for suspicious activity
- Establish clear legal frameworks for IP rights and licensing

### Error Codes

- `u100`: Owner-only operation
- `u101`: IP not found
- `u102`: Sequence hash already registered
- `u103`: Unauthorized operation
- `u104`: Invalid license configuration
- `u105`: License expired
- `u106`: Invalid price (must be > 0)
- `u107`: Transfer failed
- `u108`: Invalid IP type
- `u109`: License already exists
- `u110`: Fee exceeds maximum

## Contract Architecture

### Data Structures

**IP Registry Map**
Stores core IP metadata indexed by IP ID.

**License Terms Map**
Stores licensing configuration for each IP asset.

**Active Licenses Map**
Tracks all active licenses with composite key (ip-id, licensee).

**Verification Status Map**
Stores verification information for quality assurance.

### Token Model

BioSeq uses a non-fungible token (NFT) standard where each IP asset is represented as a unique token. The token ID corresponds to the IP ID, ensuring direct correlation between the NFT and the IP registry entry.

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

This project is licensed under the MIT License. See LICENSE file for details.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Review documentation in the `/docs` directory
- Check Clarity language documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Designed to support the biotechnology research community and promote innovation in genetic sciences.
