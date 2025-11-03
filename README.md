# 🏦 Time-Locked BTC Trust Fund

A Clarity smart contract for creating time-locked trust funds on the Stacks blockchain. Perfect for setting up trust accounts for children or any beneficiary where funds should be locked until a specific time! 🔒⏰

## 🌟 Features

- ✨ Create trust funds with custom unlock times
- 👶 Perfect for children's savings accounts
- 🔐 Funds are securely locked until unlock time
- 🚨 Emergency withdrawal option for grantors
- 📊 Track multiple trusts per user
- 🕐 Block-based time locking system

## 🚀 Quick Start

### Creating a Trust Fund

```clarity
(contract-call? .time-locked-trust create-trust 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 1000000 144)
```

This creates a trust with:
- 💰 Amount: 1,000,000 microSTX (1 STX)
- ⏱️ Lock period: 144 blocks (~24 hours)
- 👤 Beneficiary: The specified principal

### Withdrawing Funds

```clarity
(contract-call? .time-locked-trust withdraw-trust u1)
```

### Checking Trust Status

```clarity
(contract-call? .time-locked-trust get-trust-status u1)
```

## 📋 Contract Functions

### 🔧 Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `create-trust` | 🎯 Create a new trust fund | `beneficiary`, `amount`, `unlock-blocks` |
| `withdraw-trust` | 💸 Withdraw unlocked funds | `trust-id` |
| `emergency-withdraw` | 🚨 Emergency withdrawal by grantor | `trust-id` |

### 📖 Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-trust` | 📄 Get trust details | Trust data |
| `get-trust-status` | 📊 Get detailed trust status | Status with unlock info |
| `get-user-trusts` | 👤 Get user's trust IDs | List of trust IDs |
| `get-grantor-trusts` | 🏛️ Get grantor's created trusts | List of trust IDs |
| `is-trust-unlocked` | 🔓 Check if trust is unlocked | Boolean |
| `get-total-trusts` | 📈 Get total number of trusts | Number |

## 💡 Usage Examples

### 🎂 Setting up a Child's Trust Fund

```clarity
;; Lock 5 STX for 1 year (approximately 52,560 blocks)
(contract-call? .time-locked-trust create-trust 'SP1234...CHILD 5000000 u52560)
```

### 🎓 College Fund (18 years)

```clarity
;; Lock funds until child turns 18 (approximately 946,080 blocks)
(contract-call? .time-locked-trust create-trust 'SP5678...STUDENT 50000000 u946080)
```

### 🔍 Monitoring Your Trusts

```clarity
;; Check all trusts for a beneficiary
(contract-call? .time-locked-trust get-user-trusts 'SP1234...CHILD)

;; Check specific trust status
(contract-call? .time-locked-trust get-trust-status u1)
```

## ⚠️ Important Notes

- 🕐 Time is measured in blocks (approximately 10 minutes per block on Stacks)
- 🔒 Only beneficiaries can withdraw unlocked funds
- 🚨 Grantors can emergency withdraw at any time
- 💰 Minimum amount must be greater than 0
- 🆔 Each trust gets a unique ID starting from 1

## 🛡️ Security Features

- ✅ Authorization checks for all operations
- 🔐 Funds locked in contract until unlock time
- 🚫 Prevents double withdrawals
- ⚡ Emergency controls for grantors

## 🏗️ Development

Built with Clarinet for the Stacks blockchain. Deploy using:

```bash
clarinet deploy
```

## 📝 Error Codes

| Code | Description |
|------|-------------|
| u100 | Not authorized |
| u101 | Trust not found |
| u102 | Trust still locked |
| u103 | Invalid unlock time |
| u104 | Insufficient balance |
| u105 | Trust already exists |
| u106 | Invalid amount |
| u107 | Withdrawal failed |

---

🎉 Start building generational wealth with time-locked trust funds today!
```

**Git Commit Message:**
```
feat: implement time-locked BTC trust fund smart contract with beneficiary system
```

**GitHub Pull Request Title:**
```
🏦 Add Time-Locked Trust Fund Smart Contract MVP
```

**GitHub Pull Request Description:**
```
## 🎯 Summary
Added a complete MVP implementation of a time-locked trust fund smart contract that allows users to create trust accounts for beneficiaries (perfect for children's savings) with customizable unlock times.

## ✨ Features Added
- Trust fund creation with custom lock periods
- Secure withdrawal system for beneficiaries
- Emergency withdrawal capability for grantors
- Comprehensive trust tracking and status monitoring
- Block-based time locking mechanism

## 🔧 Technical Details
- 150+ lines of clean Clarity code
- Complete error handling with descriptive error codes
- Read-only functions for trust monitoring
- Efficient data structures for multi-trust management
- STX transfer integration for fund locking/unlocking

## 📚 Documentation
- Comprehensive README with usage examples
- Function reference table
- Security notes and best practices
- Development setup instructions

Ready for deployment and testing! 🚀
