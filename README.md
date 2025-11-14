
## Overview

ShortFi is a blockchain-based platform for independent filmmakers to submit, curate, and monetize short films through a transparent on-chain marketplace. The platform enables creators to showcase their work while allowing community members to participate in curation through voting and staking mechanisms.

## Core Features

### Film Submission System
- Filmmakers can submit their short films with metadata (title, description, IPFS hash, duration)
- Submission requires a small fee to prevent spam
- Each film receives a unique identifier for tracking and reference

### Community Curation
- Community members can vote on submitted films using a weighted voting system
- Voting power is determined by staked tokens
- Films that reach minimum threshold become featured
- Curation helps surface quality content to the community

### Revenue Distribution
- Films can be purchased or rented by viewers
- Revenue splits automatically between filmmaker and platform
- Transparent on-chain payment tracking
- Support for tips and donations to filmmakers

### Staking Mechanism
- Users stake tokens to gain voting power in curation
- Stakers earn rewards from platform fees
- Lock periods ensure long-term community alignment
- Unstaking with cooldown period to prevent gaming

### Film Discovery
- Browse films by submission date, curation score, and popularity
- Search functionality through metadata indexing
- Featured films showcase for top-rated content
- Filmmaker portfolio pages with submission history

## Smart Contract Architecture

The ShortFi contract manages:
- Film metadata storage and retrieval
- Submission and purchase transactions
- Voting and curation logic
- Staking and reward distribution
- Access control and ownership verification

## Technical Specifications

- **Language**: Clarity (Stacks blockchain)
- **Storage**: Film metadata on-chain, video content on IPFS
- **Tokens**: STX for payments, custom token for governance
- **Testing**: Clarinet test suite included

## Installation

```bash
# Clone the repository
git clone [repository-url]

# Navigate to project
cd shortfi

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Usage

### Submit a Film
```clarity
(contract-call? .shortfi submit-film 
  "My Short Film" 
  "A compelling story about..." 
  "QmX...hash" 
  u600)
```

### Vote on a Film
```clarity
(contract-call? .shortfi vote-film u1 u100)
```

### Purchase a Film
```clarity
(contract-call? .shortfi purchase-film u1)
```

### Stake Tokens
```clarity
(contract-call? .shortfi stake-tokens u1000)
```

## Development

Built with Clarinet CLI for local development and testing. The contract follows best practices for Clarity development with comprehensive error handling and security measures.

## License

MIT License - Free for educational and commercial use

## Contributing

Filmmakers, developers, and blockchain enthusiasts are welcome to contribute to the platform's growth and improvement.
