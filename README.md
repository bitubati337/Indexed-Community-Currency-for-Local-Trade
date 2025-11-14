# 🏪 Indexed Community Currency for Local Trade

A stable local token system built on Stacks blockchain that promotes local commerce through basket-pegged currency and on-chain merchant settlements.

## 🎯 Overview

This smart contract implements a community currency (COMM) that maintains stability through a basket of assets while enabling seamless merchant transactions within local economies. The system enforces transparent issuance and redemption rules through Clarity smart contract logic.

## ✨ Key Features

- 💰 **SIP-010 Compliant Token**: Fully compatible with Stacks token standards
- 🧺 **Basket Pegging**: Maintains stability through weighted asset baskets
- 🏪 **Merchant Settlement**: Direct on-chain payments to registered merchants
- 🔒 **Controlled Issuance**: Owner-managed token supply with toggle controls
- 💱 **Redemption System**: Token burning with basket value backing
- 📊 **Real-time Tracking**: Event logging for all merchant settlements

## 🚀 Getting Started

### Prerequisites
- Clarinet installed
- Stacks wallet for testing

### Installation
```bash
git clone <repository-url>
cd Indexed-Community-Currency-for-Local-Trade
clarinet console
```

## 📖 Usage

### For Contract Owners

#### Register a Merchant 🏪
```clarity
(contract-call? .Indexed-Community-Currency-for-Local-Trade register-merchant 'SP1ABCD...)
```

#### Add Basket Asset 🧺
```clarity
(contract-call? .Indexed-Community-Currency-for-Local-Trade add-basket-asset "USD" u500000 u1000000)
```

#### Issue Tokens 💎
```clarity
(contract-call? .Indexed-Community-Currency-for-Local-Trade issue-tokens 'SP1RECIPIENT... u1000000)
```

### For Community Members

#### Check Your Balance 💳
```clarity
(contract-call? .Indexed-Community-Currency-for-Local-Trade get-balance tx-sender)
```

#### Pay a Merchant 💸
```clarity
(contract-call? .Indexed-Community-Currency-for-Local-Trade merchant-settlement 'SP1MERCHANT... u50000 "Coffee purchase")
```

#### Redeem Tokens 🔄
```clarity
(contract-call? .Indexed-Community-Currency-for-Local-Trade redeem-tokens u100000)
```

### For Merchants

#### Check Merchant Status ✅
```clarity
(contract-call? .Indexed-Community-Currency-for-Local-Trade is-merchant 'SP1MERCHANT...)
```

## 🛠️ Contract Functions

### Public Functions
- `transfer`: Transfer tokens between accounts
- `register-merchant`: Add authorized merchant (owner only)
- `remove-merchant`: Remove merchant authorization (owner only)
- `add-basket-asset`: Add asset to stability basket (owner only)
- `update-basket-asset`: Update asset values (owner only)
- `issue-tokens`: Mint new tokens (owner only)
- `redeem-tokens`: Burn tokens for value
- `merchant-settlement`: Pay registered merchants
- `toggle-issuance`: Enable/disable token issuance (owner only)

### Read-Only Functions
- `get-name`, `get-symbol`, `get-decimals`: Token metadata
- `get-balance`: Check account balance
- `get-total-supply`: Current token supply
- `is-merchant`: Verify merchant status
- `get-basket-asset`: View basket asset details
- `get-redemption-rate`: Current redemption rate
- `get-basket-value`: Total basket value

## 🎪 Community Impact

This system promotes local economic resilience by:
- 🌱 Encouraging local spending through merchant network
- 📈 Maintaining price stability via basket pegging  
- 🔍 Providing transparent transaction records
- 💪 Reducing dependency on external financial systems
- 🤝 Building stronger community economic ties

## 🔧 Technical Details

- **Token Standard**: SIP-010
- **Decimals**: 6
- **Basket Weighting**: Dynamic asset allocation
- **Settlement Tracking**: On-chain event logging
- **Access Control**: Owner-based permissions

## 📋 Testing

```bash
clarinet test
```

Run the included test suite to verify all contract functionality works as expected.

## 🤝 Contributing

Contributions welcome! Please ensure all tests pass and follow Clarity best practices.

## 📄 License

MIT License - see LICENSE file for details.
