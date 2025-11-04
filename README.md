# Budget-Spreadsheet-Fanfiction

Where your future frugal self lives, but only in hypothetical cells.

## Overview

Budget-Spreadsheet-Fanfiction is a Clarity smart contract system built on the Stacks blockchain that helps you track and manage your financial habits with a touch of self-aware humor. This project consists of two interconnected smart contracts designed to bring transparency and accountability to your spending patterns.

## Smart Contracts

### 1. subscription-whereabouts-tracker

Maps recurring charges to memories of free trials long past.

This contract helps you:
- Track all your active subscriptions
- Record subscription start dates and billing cycles
- Monitor which free trials have converted to paid subscriptions
- Calculate total recurring monthly expenses
- Get alerts about forgotten subscriptions

**Key Features:**
- Add and remove subscriptions
- Update subscription details (amount, frequency, status)
- Query all active subscriptions
- View subscription history
- Calculate total monthly burn rate

### 2. treat-yourself-justifier

Reroutes savings into morale 'investments' with charts.

This contract enables you to:
- Create "morale investment" budgets for guilt-free spending
- Track treat-yourself expenses against allocated budgets
- Visualize spending patterns
- Set justification thresholds
- Maintain accountability while allowing controlled indulgence

**Key Features:**
- Create and manage treat budgets
- Log treat expenses with justifications
- Query remaining budget balances
- View treat history and patterns
- Set budget limits and alerts

## Technology Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Testing:** Clarinet + Vitest

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Stacks wallet (for deployment)

### Installation

```bash
# Clone the repository
git clone https://github.com/ibrahimmusa56709-star/Budget-Spreadsheet-Fanfiction.git

# Navigate to project directory
cd Budget-Spreadsheet-Fanfiction

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start Clarinet console
clarinet console
```

### Testing

The project includes comprehensive test suites for both contracts:

```bash
# Run all tests
npm test

# Run specific contract tests
npm test subscription-whereabouts-tracker
npm test treat-yourself-justifier
```

## Project Structure

```
Budget-Spreadsheet-Fanfiction/
├── contracts/
│   ├── subscription-whereabouts-tracker.clar
│   └── treat-yourself-justifier.clar
├── tests/
│   ├── subscription-whereabouts-tracker.test.ts
│   └── treat-yourself-justifier.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Usage Examples

### Tracking a Subscription

```clarity
;; Add a new subscription
(contract-call? .subscription-whereabouts-tracker add-subscription
  "Netflix"
  u1599  ;; $15.99 in micro-units
  u30    ;; 30-day billing cycle
  u123456789  ;; start block height
)
```

### Creating a Treat Budget

```clarity
;; Set up a treat-yourself budget
(contract-call? .treat-yourself-justifier create-budget
  "Coffee Runs"
  u5000  ;; $50.00 monthly allocation
  u30    ;; 30-day period
)
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the MIT License.

## Disclaimer

This is a personal finance tracking tool built on blockchain technology. While it provides transparency and immutability, always maintain traditional financial records and consult with financial professionals for serious financial planning.

## Contact

For questions, issues, or suggestions, please open an issue on GitHub.

---

*Remember: A budget spreadsheet is just fanfiction until you actually follow it.* 📊💸
