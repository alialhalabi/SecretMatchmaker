# 🤝 Secret Matchmaker - Hackathon Team Formation

> **Private matchmaking for hackathon teams: encrypted skills & interests, computed matches without revealing profiles**

A smart contract based on [Zama FHEVM](https://www.zama.ai/fhevm) for confidential hackathon team matchmaking. Participants register encrypted skill bitmasks and interest categories, and matches are computed using Fully Homomorphic Encryption (FHE) without revealing individual profiles.

## 📋 Table of Contents

- [Project Idea](#-project-idea)
- [Architecture](#️-architecture)
- [Installation](#-installation)
- [Launch](#-launch)
  - [Backend (Smart Contract)](#backend-smart-contract)
  - [Frontend](#frontend)
- [Deploy Contract](#️-deploy-contract)
- [Example Commands](#-example-commands)
- [Contract Address](#-contract-address)
- [Resources](#-resources)

---

## 💡 Project Idea

**Problem:** At hackathons, participants want to find teammates with complementary skills and shared interests, but sharing full profiles publicly can lead to bias, privacy concerns, or mismatched expectations.

**Solution:** Using Fully Homomorphic Encryption (FHE) from Zama enables:

1. **Participants** register with encrypted data:
   - **Skills Bitmask** (uint32): Each bit represents a skill (e.g., bit 0 = Python, bit 1 = React, etc.)
   - **Interest Category** (uint32): Hackathon track/domain (e.g., 1 = Backend, 2 = Frontend, 4 = ML, etc.)
   - All values stored as encrypted `euint32` on-chain

2. **Match Computation** happens under encryption:
   - Contract compares two participants: `computeMatch(address a, address b)`
   - **Match Logic:**
     ```
     hasCommonSkills = (skills_a & skills_b) != 0  // bitwise AND to find overlap
     sameInterest = (interest_a == interest_b)      // same hackathon track
     match = hasCommonSkills AND sameInterest       // encrypted boolean result
     ```

3. **Private Decryption**:
   - Uses **EIP-712 User Decrypt** (signature via MetaMask)
   - Participant sees only: ✅ **MATCH!** or ❌ **NO MATCH**
   - No one can see actual skills, interests, or match scores

### 🎯 Benefits

- ✅ **Complete Privacy**: Skills and interests remain encrypted on-chain
- ✅ **Encrypted Computation**: FHE operations compute matches without decryption
- ✅ **Boolean Result Only**: Users only learn if they match, not why or which skills overlap
- ✅ **Decentralized**: Fully on-chain without trusted third parties
- ✅ **Fair Matching**: Algorithm ensures both common skills AND shared interests

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    Frontend (Holographic UI)                    │
│  • Register Profile: Skills Bitmask + Interest Category        │
│  • Compute Match: Compare Two Participants                     │
│  • View Results: Decrypt Match Boolean (EIP-712)               │
│  • Activity Terminal: Real-time Logs                           │
└─────────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────────┐
│                    Zama Relayer SDK (JS)                        │
│  • Client-side Encryption (euint32 × 2)                        │
│  • EIP-712 Signature Generation                                │
│  • User Decrypt API                                            │
└─────────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────────┐
│                 Smart Contract (SecretMatchmaker)               │
│  • registerParticipant(skills, interest, attestation)          │
│  • computeMatch(address a, address b)                          │
│  • getMatchHandle(address a, address b) → bytes32              │
│  • publishMatch(a, b) — owner only                             │
│  • FHE Operations: and, eq, not, allow, makePubliclyDecryptable│
└─────────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────────┐
│                Zama FHEVM (Ethereum Sepolia Testnet)            │
│  • Fully Homomorphic Encryption on-chain                       │
│  • Encrypted State Storage (euint32, ebool)                    │
└─────────────────────────────────────────────────────────────────┘
```

### 📦 Technology Stack

**Smart Contract:**
- Solidity ^0.8.24
- Zama FHEVM (@fhevm/solidity ^0.8.0)
- Hardhat ^2.26.0
- Deployed on Sepolia Testnet

**Frontend:**
- Pure HTML/CSS/JavaScript (no framework)
- Ethers.js v6.13.4
- Zama Relayer SDK v0.2.0
- Holographic/Futuristic UI Design
- MetaMask Integration

---

## 🛠 Installation

### Prerequisites

- Node.js >= 20
- npm >= 7.0.0
- MetaMask browser extension
- Sepolia ETH (for testing)

### Clone Repository

```bash
git clone <repository-url>
cd zama-projects
```

### Install Dependencies

```bash
npm install
```

### Configure Environment

Create `.env` file (optional for deployment):

```bash
# .env
MNEMONIC="your twelve word seed phrase here"
INFURA_API_KEY="your_infura_api_key"
ETHERSCAN_API_KEY="your_etherscan_api_key"
```

Or use Hardhat vars (recommended):

```bash
npx hardhat vars set MNEMONIC "your twelve word seed phrase"
npx hardhat vars set INFURA_API_KEY "your_infura_api_key"
npx hardhat vars set ETHERSCAN_API_KEY "your_etherscan_api_key"
```

---

## 🚀 Launch

### Backend (Smart Contract)

#### 1. Compile Contract

```bash
npm run compile
```

Output:
```
Compiled 7 Solidity files successfully (evm target: cancun).
```

#### 2. Deploy to Sepolia

```bash
npm run deploy:sepolia
```

The deploy script automatically detects `SecretMatchmaker.sol` and deploys it.

Output example:
```
====================================================
Deploying SecretMatchmaker
Resolved FQN: contracts/SecretMatchmaker.sol:SecretMatchmakingSecretMatchmaker
From: 0xYourDeployerAddress
Args: []
====================================================

Deployed at: 0xEE67cc5aE210e0673464c80f65fdc0637f405a47
```

#### 3. Verify Contract (Optional)

```bash
npx hardhat verify --network sepolia 0xEE67cc5aE210e0673464c80f65fdc0637f405a47
```

### Frontend

#### 1. Open Frontend

Navigate to the frontend directory:

```bash
cd frontend/public
```

#### 2. Serve Frontend

You can use any static file server. Examples:

**Using Python:**
```bash
python3 -m http.server 8000
```

**Using Node.js http-server:**
```bash
npx http-server -p 8000
```

**Using VS Code Live Server:**
- Right-click `index.html` → "Open with Live Server"

#### 3. Access in Browser

```
http://localhost:8000/index.html
```

#### 4. Connect MetaMask

1. Click **🔌 Connect Wallet**
2. Approve MetaMask connection
3. Switch to **Sepolia** network if needed

---

## 🛠️ Deploy Contract

### Method 1: Using npm script (Recommended)

```bash
npm run deploy:sepolia
```

### Method 2: Using Hardhat directly

```bash
npx hardhat deploy --network sepolia
```

### Method 3: Manual deployment with constructor args

If you need to pass constructor arguments:

```bash
export CONSTRUCTOR_ARGS='[]'
npm run deploy:sepolia
```

### Deployment Output

```
====================================================
Deploying SecretMatchmakingSecretMatchmaker
Resolved FQN: contracts/SecretMatchmaker.sol:SecretMatchmakingSecretMatchmaker
From: 0xYourAddress
Args: []
====================================================

✅ Deployed at: 0xEE67cc5aE210e0673464c80f65fdc0637f405a47
```

### Update Frontend with New Contract Address

After deployment, update the contract address in `frontend/public/index.html`:

```javascript
const CONFIG = {
  CONTRACT_ADDRESS: "0xEE67cc5aE210e0673464c80f65fdc0637f405a47", // ← Update this
  RELAYER_URL: "https://relayer.testnet.zama.cloud",
  CHAIN_ID_HEX: "0xaa36a7",
  NETWORK_NAME: "Sepolia"
};
```

---

## 💻 Example Commands

### Test Scenario: Two Participants Matching

#### Participant A (from wallet 0xAAA...):

1. **Register Profile:**
   - Skills: `255` (binary: 11111111 — has skills 0-7)
   - Interest: `Backend (1)`
   - Click **📝 Register Participant**
   - Wait for transaction confirmation ✅

#### Participant B (from wallet 0xBBB...):

1. **Switch to another MetaMask account**
2. **Register Profile:**
   - Skills: `15` (binary: 00001111 — has skills 0-3)
   - Interest: `Backend (1)`
   - Click **📝 Register Participant**

3. **Compute Match:**
   - Go to **🤝 Compute Match** tab
   - Enter Participant A's address: `0xAAA...`
   - Click **🎯 Compute Match (Boolean)**
   - Wait for transaction ✅

4. **View Result:**
   - Go to **📊 View Results** tab
   - Enter **Your Address**: `0xBBB...` (auto-filled)
   - Enter **Candidate Address**: `0xAAA...`
   - Click **📋 Get Handle**
   - Click **🔓 Decrypt Match** (sign EIP-712)
   - Result: **✅ MATCH!** (because: common skills 0-3 AND same interest Backend)

### Skills Bitmask Examples

```javascript
// Example skills bitmask (uint32):
1    = 00000001 (binary) → Skill #0 only
3    = 00000011 (binary) → Skills #0, #1
15   = 00001111 (binary) → Skills #0, #1, #2, #3
255  = 11111111 (binary) → Skills #0-7
1023 = 1111111111 (binary) → Skills #0-9

// Bitwise AND to find common skills:
255 & 15 = 15 (≠ 0) → Has common skills ✅
255 & 0  = 0  (= 0) → No common skills ❌
```

### Interest Categories

```
1 = Backend
2 = Frontend
4 = Machine Learning
8 = Blockchain
16 = Design
32 = Data Science
64 = DevOps
128 = Mobile
```

---

## 📍 Contract Address

**Network:** Ethereum Sepolia Testnet
**Contract Address:** `0xEE67cc5aE210e0673464c80f65fdc0637f405a47`

**Etherscan:** https://sepolia.etherscan.io/address/0xEE67cc5aE210e0673464c80f65fdc0637f405a47

**Contract Functions:**

| Function | Description | Access |
|----------|-------------|--------|
| `registerParticipant(skills, interest, attestation)` | Register with encrypted skills + interest | Public |
| `computeMatch(address a, address b)` | Compute encrypted match between two participants | Public |
| `getMatchHandle(address a, address b)` | Get encrypted match handle for decryption | Public (view) |
| `publishMatch(address a, address b)` | Make match result publicly decryptable | Owner only |
| `grantMatchAccess(a, b, to)` | Grant decrypt access to third party | Owner only |
| `isRegistered(address)` | Check if address is registered | Public (view) |
| `participantCount()` | Get total registered participants | Public (view) |

---

**Design Features:**
- 🎨 Holographic orbs with cyan/magenta/purple gradients
- ⬡ Animated hexagon pattern background
- 🔮 Glass morphism effects with backdrop blur
- 🌈 Neon color scheme (cyan, magenta, lime, pink)
- ⚡ Real-time activity terminal with color-coded logs
- 🎭 Futuristic fonts: Audiowide, Exo 2, Share Tech Mono

---

### Gas Costs (Approximate)

| Operation | Gas Cost | USD (@ 20 gwei, $3000 ETH) |
|-----------|----------|----------------------------|
| Register Participant | ~250,000 | ~$15 |
| Compute Match | ~300,000 | ~$18 |
| Get Match Handle | ~30,000 | ~$2 |
| Decrypt (off-chain) | Free | $0 |

*Note: Actual costs vary based on network congestion*

---

## 📚 Resources

### Zama Documentation
- [Zama FHEVM](https://docs.zama.ai/fhevm)
- [Zama Relayer SDK](https://docs.zama.ai/fhevm/relayer)
- [FHE Operations](https://docs.zama.ai/fhevm/fundamentals/types)
- [EIP-712 Decrypt](https://docs.zama.ai/fhevm/guides/decrypt)

### Ethereum Tools
- [Hardhat](https://hardhat.org/)
- [Ethers.js](https://docs.ethers.org/)
- [MetaMask](https://metamask.io/)
- [Sepolia Testnet](https://sepolia.etherscan.io/)

### Project Resources
- Contract: `contracts/SecretMatchmaker.sol`
- Frontend: `frontend/public/index.html`
- Deployment: `deploy/deploy.ts`
- Hardhat Config: `hardhat.config.ts`

---

## 📄 License

This project is licensed under the BSD-3-Clause-Clear License - see the [LICENSE](LICENSE) file for details.

---

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

---

## 🙏 Acknowledgments

- Built with [Zama FHEVM](https://www.zama.ai/)
- Based on [fhevm-hardhat-template](https://github.com/zama-ai/fhevm-hardhat-template)
- Designed for hackathon team formation with privacy-preserving technology

---

**Made with ❤️ for hackathons worldwide 🌍**