A blockchain-based procurement platform built on Stacks that brings transparency and accountability to government contracting processes. Track tenders, bids, and contract execution with complete visibility and immutable audit trails.

## ✨ Key Features

- 📝 **Smart Contract Bidding**: Automated bidding system with transparent evaluation
- 👁️ **Public Transparency**: All proposals and evaluations are publicly accessible
- 💰 **Milestone Payments**: Automated payments triggered by milestone completion
- ⭐ **Contractor Ratings**: Performance-based rating system for contractors
- 🔍 **Immutable Audit Trail**: Complete history stored on Bitcoin via Stacks
- 🚫 **Contractor Blacklist**: Contract creators can blacklist unreliable bidders to enhance security

## 🚀 Usage

### Creating a Procurement Contract

```clarity
(contract-call? .transparent-public-procurement-system create-contract 
  "Road Construction Project" 
  "Build 10km highway connecting districts A and B"
  u1000000  ;; budget in micro-STX
  u1000     ;; deadline in blocks
)
```

### Submitting a Bid

```clarity
(contract-call? .transparent-public-procurement-system submit-bid 
  u1        ;; contract-id
  u800000   ;; bid amount
  "We propose to complete this project using modern techniques..."
)
```

### Accepting a Bid

```clarity
(contract-call? .transparent-public-procurement-system accept-bid 
  u1  ;; contract-id
  u1  ;; bid-id
)
```

### Creating Milestones

```clarity
(contract-call? .transparent-public-procurement-system create-milestone 
  u1  ;; contract-id
  "Site preparation and foundation"
  u200000  ;; milestone amount
)
```

### Completing Milestones

```clarity
(contract-call? .transparent-public-procurement-system complete-milestone 
  u1  ;; milestone-id
)
```

### Rating Contractors

```clarity
(contract-call? .transparent-public-procurement-system rate-contractor 
  u1  ;; contract-id
  u5  ;; rating (1-5 stars)
)
```

## 🔍 Query Functions

### Get Contract Details
```clarity
(contract-call? .transparent-public-procurement-system get-contract u1)
```

### Get Bid Information
```clarity
(contract-call? .transparent-public-procurement-system get-bid u1)
```

### Get Contractor Rating
```clarity
(contract-call? .transparent-public-procurement-system get-contractor-rating 'SP1234...)
```

### Get Payment Status
```clarity
(contract-call? .transparent-public-procurement-system get-contract-payment-status u1)
```

## 📊 Contract Status Flow

1. **Open** → Contract created, accepting bids
2. **Awarded** → Bid accepted, contractor assigned
3. **In Progress** → Milestones being completed
4. **Completed** → All milestones finished and rated

## 🏗️ Development

### Prerequisites
- Clarinet CLI
- Node.js
- Stacks Wallet

### Setup
```bash
git clone <repository>
cd transparent-public-procurement-system
clarinet console
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy --testnet
```

## 🛡️ Security Features

- ✅ Owner-only contract creation controls
- ✅ Bid deadline enforcement
- ✅ Milestone completion verification
- ✅ Payment amount validation
- ✅ Authorization checks for all critical functions
- ✅ Blacklist enforcement for bids

## 🌟 Benefits

- **🔒 Corruption Prevention**: Transparent bidding eliminates under-the-table deals
- **📈 Accountability**: Public milestone tracking ensures project completion
- **💎 Quality Assurance**: Contractor rating system promotes excellence
- **🏦 Financial Transparency**: All payments are publicly auditable
- **📜 Legal Compliance**: Immutable records provide legal evidence
- **🚫 Fraud Prevention**: Blacklist system blocks known unreliable bidders

## 📄 License

MIT License

## 🤝 Contributing

Contributions welcome! Please read our contributing guidelines and submit pull requests.

---

*Built with ❤️ for transparent governance*

### Withdrawing a Bid

```clarity
(contract-call? .transparent-public-procurement-system withdraw-bid 
  u1  ;; bid-id
)
```

This allows bidders to withdraw their submitted bids before they are accepted, providing flexibility in the bidding process.

### Bid Deposit System

```clarity
(contract-call? .transparent-public-procurement-system submit-bid
  u1        ;; contract-id
  u800000   ;; bid amount
  "We propose to complete this project using modern techniques..."
)
```

This feature requires bidders to deposit 10% of their bid amount as collateral, enhancing bid credibility and preventing frivolous submissions.

### Withdrawing a Bid with Deposit Refund

```clarity
(contract-call? .transparent-public-procurement-system withdraw-bid
  u1  ;; bid-id
)
```

Bidders can withdraw their bids before acceptance and receive a full refund of their deposit.

### Accepting a Bid with Deposit Return

```clarity
(contract-call? .transparent-public-procurement-system accept-bid
  u1  ;; contract-id
  u1  ;; bid-id
)
```

When a bid is accepted, the winning bidder receives their deposit back as part of the contract award.

### Get Bid Deposit Information

```clarity
(contract-call? .transparent-public-procurement-system get-bid-deposit u1)
```

### Cancelling a Contract

```clarity
(contract-call? .transparent-public-procurement-system cancel-contract
  u1  ;; contract-id
)
```

This feature allows contract creators to cancel open contracts before any bids are accepted, providing flexibility in project management and preventing unnecessary bidding on cancelled projects.
Query the deposit details for any bid, including amount and refund status.

### Managing Contractor Blacklist

```clarity
(contract-call? .transparent-public-procurement-system add-to-blacklist
  u1  ;; contract-id
  'SP1234...  ;; bidder principal
)
```

This allows contract creators to prevent specific principals from bidding on their contracts, enhancing security by blocking potentially unreliable bidders.

```clarity
(contract-call? .transparent-public-procurement-system remove-from-blacklist
  u1  ;; contract-id
  'SP1234...  ;; bidder principal
)
```

This removes a principal from the blacklist, allowing them to bid again if circumstances change.
