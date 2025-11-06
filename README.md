# 🏷️ Trademark Registry on Blockchain

A decentralized trademark registration system built on the Stacks blockchain using Clarity smart contracts. Register unique names and logos immutably with cryptographic hash proofs.

## ✨ Features

- 🔐 **Immutable Registration**: Register trademarks permanently on the blockchain
- 🔍 **Hash Verification**: Prevent duplicate content using cryptographic hashes
- ⏰ **Expiration System**: Trademarks expire and need renewal to stay active
- 🔄 **Transfer Ownership**: Transfer trademark ownership between users
- 💰 **Registration Fees**: Configurable STX fees for registration and renewal
- 📊 **Query Functions**: Check availability, ownership, and status

## 🚀 Quick Start

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm/yarn

### Installation
```bash
git clone https://github.com/danielmarrio14/Trademark-Registry-on-Blockchain
cd Trademark-Registry-on-Blockchain
npm install
```

### Deploy Contract
```bash
clarinet deploy
```

### Run Tests
```bash
clarinet test
```

## 📋 Contract Functions

### 🔒 Public Functions

#### `register-trademark`
Register a new trademark with name and content hash.
```clarity
(register-trademark "MyBrand" 0x1234567890abcdef...)
```

#### `renew-trademark`
Renew an existing trademark to extend expiration.
```clarity
(renew-trademark "MyBrand")
```

#### `transfer-trademark`
Transfer ownership of a trademark to another user.
```clarity
(transfer-trademark "MyBrand" 'SP1234567890...)
```

#### `deactivate-trademark`
Deactivate a trademark (owner only).
```clarity
(deactivate-trademark "MyBrand")
```

### 👁️ Read-Only Functions

#### `get-trademark`
Get complete trademark information.
```clarity
(get-trademark "MyBrand")
```

#### `is-trademark-available`
Check if a trademark name is available.
```clarity
(is-trademark-available "MyBrand")
```

#### `is-hash-available`
Check if a content hash is available.
```clarity
(is-hash-available 0x1234567890abcdef...)
```

#### `get-trademark-status`
Get detailed status of a trademark.
```clarity
(get-trademark-status "MyBrand")
```

## ⚙️ Configuration

### Registration Fee
Default: 1 STX (1,000,000 microSTX)

### Renewal Period
Default: 52,560 blocks (~1 year)

### Admin Functions
- `update-registration-fee`: Change registration/renewal fee
- `update-renewal-period`: Change renewal period

## 🔧 Usage Examples

### Register a New Trademark
```clarity
;; Register "CoolBrand" with SHA256 hash of logo
(contract-call? .trademark-registry register-trademark 
  "CoolBrand" 
  0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890)
```

### Check Availability
```clarity
;; Check if name is available
(contract-call? .trademark-registry is-trademark-available "CoolBrand")

;; Check if hash is available  
(contract-call? .trademark-registry is-hash-available 0xabcdef...)
```

### Transfer Ownership
```clarity
;; Transfer to new owner
(contract-call? .trademark-registry transfer-trademark 
  "CoolBrand" 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## 🛡️ Security Features

- ✅ Owner-only functions protected by authentication
- ✅ Duplicate name and hash prevention
- ✅ Expiration checks for active trademarks
- ✅ STX payment verification before registration
- ✅ Input validation for names and hashes

## 📊 Error Codes

- `u1`: Unauthorized access
- `u2`: Trademark already exists
- `u3`: Trademark not found
- `u4`: Invalid owner
- `u5`: Invalid hash
- `u6`: Invalid name

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📄 License

MIT License - see LICENSE file for details

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
