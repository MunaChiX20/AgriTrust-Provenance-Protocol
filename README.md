# AgriTrust Provenance Protocol

A blockchain-based smart contract for transparent agricultural supply chain tracking using NFTs. This protocol enables farmers, distributors, and retailers to create a verifiable record of agricultural products from farm to consumer.

## Overview

The Agri-Trust Protocol creates an immutable and transparent supply chain for agricultural products by:
- Registering participants (farmers, distributors, retailers) in the network
- Minting unique NFTs for product batches
- Tracking custody transfers throughout the supply chain
- Maintaining complete provenance records

## Features

- **Participant Registration**: Secure registration system for supply chain actors
- **NFT-Based Tracking**: Each product batch is represented as a unique NFT
- **Custody History**: Complete tracking of product ownership changes
- **Role-Based Access**: Different permissions for farmers, distributors, and retailers
- **Input Validation**: Comprehensive validation to prevent data corruption
- **Supply Chain Transparency**: Full visibility into product journey

## Contract Architecture

### Data Structures

- **participant-roles**: Maps principals to their roles (farmer, distributor, retailer)
- **farms**: Stores participant details (name, location, certification)
- **custody-history**: Tracks the complete ownership history of each product batch
- **agri-batch NFT**: Non-fungible tokens representing product batches

### Access Control

- **Contract Owner**: Can register new participants
- **Farmers**: Can mint new product batch NFTs
- **All Participants**: Can transfer custody of NFTs they own

## Usage

### 1. Registering Participants

Only the contract owner can register new participants:

```clojure
(contract-call? .agri-trust-protocol register-participant 
  'SP1FARMER123... 
  "farmer" 
  "Green Valley Farm" 
  "California, USA" 
  "Organic Certified")
```

**Parameters:**
- `principal-to-register`: The wallet address of the participant
- `role`: Must be "farmer", "distributor", or "retailer"
- `name`: Company or farm name (1-50 characters)
- `location`: Physical location (1-100 characters)
- `certification`: Relevant certifications (up to 50 characters, optional)

### 2. Minting Product Batches

Only registered farmers can mint new product batches:

```clojure
(contract-call? .agri-trust-protocol mint-product-batch 
  u"https://metadata.example.com/batch/12345")
```

**Parameters:**
- `metadata-uri`: URI pointing to product metadata (must not be empty)

**Returns:** The new token ID for the minted batch

### 3. Transferring Custody

Any NFT owner can transfer custody to another registered participant:

```clojure
(contract-call? .agri-trust-protocol transfer-custody 
  u123 
  'SP1DISTRIBUTOR456...)
```

**Parameters:**
- `token-id`: The ID of the NFT to transfer
- `new-custodian`: Principal of the new owner (must be registered)

## Read-Only Functions

### Get Participant Details
```clojure
(contract-call? .agri-trust-protocol get-participant-details 'SP1FARMER123...)
```

### Get Participant Role
```clojure
(contract-call? .agri-trust-protocol get-participant-role 'SP1FARMER123...)
```

### Get Custody History
```clojure
(contract-call? .agri-trust-protocol get-custody-history u123)
```

### Get Current Owner
```clojure
(contract-call? .agri-trust-protocol get-owner u123)
```

### Get Total Supply
```clojure
(contract-call? .agri-trust-protocol get-total-supply)
```

### Check Participant Role
```clojure
(contract-call? .agri-trust-protocol is-participant-role 'SP1FARMER123... "farmer")
```

### Get Custody Count
```clojure
(contract-call? .agri-trust-protocol get-custody-count u123)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller not authorized for this action |
| u101 | ERR-FARM-NOT-FOUND | Participant not found in registry |
| u102 | ERR-PRODUCT-NOT-FOUND | Product batch NFT not found |
| u103 | ERR-ALREADY-REGISTERED | Participant already registered |
| u104 | ERR-INVALID-PARTICIPANT-TYPE | Invalid participant type or unregistered participant |
| u105 | ERR-CUSTODY-CHAIN-BROKEN | Custody chain validation failed |
| u106 | ERR-EMPTY-METADATA-URI | Metadata URI cannot be empty |
| u107 | ERR-CUSTODY-UPDATE-FAILED | Failed to update custody history |

## Events

The contract emits the following events:

### Mint Event
```clojure
{ type: "mint", token-id: u123, owner: 'SP1FARMER123..., metadata-uri: "https://..." }
```

### Transfer Event
```clojure
{ type: "transfer", token-id: u123, from: 'SP1FARMER123..., to: 'SP1DISTRIBUTOR456... }
```

## Development

### Prerequisites

- Clarinet 0.31.1 or compatible version
- Stacks blockchain environment

### Testing

Run the contract checker:
```bash
clarinet check
```

### Deployment

1. Ensure all tests pass
2. Deploy to your preferred Stacks network
3. Initialize the contract owner
4. Begin registering participants

## Supply Chain Workflow

1. **Registration**: Contract owner registers all supply chain participants
2. **Production**: Farmer mints NFT for new product batch with metadata
3. **Distribution**: Farmer transfers NFT to distributor
4. **Retail**: Distributor transfers NFT to retailer
5. **Tracking**: Complete custody history available for consumers and regulators

## Security Features

- **Input Validation**: All string inputs are validated for length and content
- **Role-Based Access**: Functions restricted to appropriate participant types
- **Ownership Verification**: Only NFT owners can transfer custody
- **Registration Requirements**: All participants must be registered before participating
- **Immutable History**: Custody records cannot be altered once created

## Use Cases

- **Food Safety**: Track contamination sources quickly
- **Organic Certification**: Verify organic claims throughout supply chain
- **Fair Trade**: Ensure ethical sourcing practices
- **Quality Assurance**: Monitor handling and storage conditions
- **Regulatory Compliance**: Provide audit trails for inspectors
- **Consumer Trust**: Allow end consumers to verify product origins

## Limitations

- Maximum 20 custody transfers per product batch
- String length limits for participant information
- Requires all participants to be pre-registered
- No built-in dispute resolution mechanism

## Contributing

1. Fork the repository
2. Create a feature branch
3. Run `clarinet check` to ensure no errors
4. Submit a pull request with detailed description

## License

This project is open source. Please refer to the license file for details.

## Contact

For questions, issues, or contributions, please open an issue in the project repository.