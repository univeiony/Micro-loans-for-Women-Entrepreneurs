# 💼 Micro-loans for Women Entrepreneurs

🚀 A decentralized lending platform built on Stacks blockchain specifically designed to empower women entrepreneurs with access to micro-loans.

## ✨ Features

- 👩‍💼 **Entrepreneur Registration**: Women can register their businesses and get verified
- 💰 **Micro-loan Requests**: Request loans between 100-10,000 STX with flexible durations
- 🤝 **Decentralized Lending**: Lenders can fund approved loan requests
- 📊 **Reputation System**: Dynamic scoring based on repayment history
- 💳 **Interest & Fees**: 5% interest rate with 2% platform fee
- ⏰ **Flexible Terms**: Loan durations from 144 to 14,400 blocks
- 🔍 **Transparency**: All loan details and statistics are publicly readable

## 🏗️ Contract Structure

### Data Maps
- `loans`: Stores all loan information
- `entrepreneurs`: Tracks verified women entrepreneurs and their profiles
- `lenders`: Maintains lender statistics and activity

### Key Constants
- Minimum loan amount: **100 STX**
- Maximum loan amount: **10,000 STX**
- Interest rate: **5%**
- Platform fee: **2%**
- Loan duration: **144-14,400 blocks**

## 📋 Usage Instructions

### For Entrepreneurs

1. **Register Your Business**
   ```clarity
   (contract-call? .micro-loans-for-women-entrepreneurs register-entrepreneur "My Business" "Technology")
   ```

2. **Request a Loan**
   ```clarity
   (contract-call? .micro-loans-for-women-entrepreneurs request-loan u1000 u1440)
   ```
   - Amount: 1000 STX
   - Duration: 1440 blocks (~10 days)

3. **Repay Your Loan**
   ```clarity
   (contract-call? .micro-loans-for-women-entrepreneurs repay-loan u1)
   ```

### For Lenders

1. **Fund a Loan**
   ```clarity
   (contract-call? .micro-loans-for-women-entrepreneurs fund-loan u1)
   ```

2. **Check Your Profile**
   ```clarity
   (contract-call? .micro-loans-for-women-entrepreneurs get-lender-profile tx-sender)
   ```

### For Platform Admin

1. **Verify an Entrepreneur**
   ```clarity
   (contract-call? .micro-loans-for-women-entrepreneurs verify-entrepreneur 'SP...)
   ```

2. **Withdraw Platform Fees**
   ```clarity
   (contract-call? .micro-loans-for-women-entrepreneurs withdraw-platform-fees)
   ```

## 🔍 Read-Only Functions

### Get Loan Details
```clarity
(contract-call? .micro-loans-for-women-entrepreneurs get-loan-details u1)
```

### Get Entrepreneur Profile
```clarity
(contract-call? .micro-loans-for-women-entrepreneurs get-entrepreneur-profile 'SP...)
```

### Get Platform Statistics
```clarity
(contract-call? .micro-loans-for-women-entrepreneurs get-platform-stats)
```

### Calculate Loan Amount with Interest
```clarity
(contract-call? .micro-loans-for-women-entrepreneurs calculate-loan-amount u1000)
```

### Check if Loan is Overdue
```clarity
(contract-call? .micro-loans-for-women-entrepreneurs is-loan-overdue u1)
```

### Get Contract Information
```clarity
(contract-call? .micro-loans-for-women-entrepreneurs get-contract-info)
```

## 🏆 Reputation System

- **Starting Score**: 100 points
- **On-time Repayment**: +10 points (max 200)
- **Late Repayment**: -20 points (min 50)
- Higher reputation scores indicate more trustworthy borrowers

## 🛡️ Security Features

- ✅ Only verified entrepreneurs can request loans
- ✅ Loan amount and duration limits enforced
- ✅ Authorization checks for all sensitive operations
- ✅ Protection against double-spending and re-entrancy
- ✅ Automatic reputation updates based on payment behavior

## 📊 Error Codes

| Code | Description |
|------|-------------|
| u100 | Not authorized |
| u101 | Loan not found |
| u102 | Insufficient funds |
| u103 | Loan already active |
| u104 | Loan already repaid |
| u105 | Invalid amount |
| u106 | Invalid duration |
| u107 | Not an entrepreneur |
| u108 | Loan overdue |
| u109 | Below minimum amount |
| u110 | Above maximum amount |

## 🚀 Getting Started

1. **Clone the repository**
   ```bash
   git clone https://github.com/your-username/Micro-loans-for-Women-Entrepreneurs.git
   cd Micro-loans-for-Women-Entrepreneurs
   ```

2. **Install Clarinet**
   ```bash
   npm install -g @hirosystems/clarinet
   ```

3. **Check the contract**
   ```bash
   clarinet check
   ```

4. **Run tests**
   ```bash
   clarinet test
   ```

5. **Deploy locally**
   ```bash
   clarinet integrate
   ```

## 📈 Business Impact

This platform aims to:
- 🌟 Increase financial inclusion for women entrepreneurs
- 💪 Build credit history through blockchain-based reputation
- 🌍 Enable global access to micro-financing
- 📱 Provide transparent and efficient lending processes
- 🤖 Reduce barriers through automated smart contracts


## 📄 License

This project is licensed under the MIT License 


---


