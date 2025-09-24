# SwapStack

**Cross-Chain Decentralized Exchange on Stacks**

SwapStack is a decentralized exchange (DEX) built on the Stacks blockchain that enables secure cross-chain atomic swaps between Bitcoin, STX, and other supported tokens. By leveraging Stacks' unique connection to Bitcoin and smart contract capabilities, SwapStack provides a trustless bridge for inter-blockchain asset transfers.

##  Features

- **Cross-Chain Atomic Swaps**: Secure, trustless swaps between different blockchain networks
- **Bitcoin Integration**: Direct Bitcoin support through Stacks' Bitcoin connection
- **Hash Time-Locked Contracts (HTLC)**: Cryptographically secured swap mechanisms
- **Multi-Token Support**: Support for STX, Bitcoin, and SIP-010 compatible tokens
- **Low Fees**: Competitive 0.25% protocol fee
- **Decentralized**: No central authority or custody of funds
- **Time-Locked Security**: Automatic refund mechanism for failed swaps

##  Architecture

SwapStack uses atomic swaps implemented through Hash Time-Locked Contracts (HTLC):

1. **Initiation**: User creates a swap with hash-locked secret
2. **Escrow**: Tokens are held in smart contract escrow
3. **Completion**: Recipient reveals secret to claim tokens
4. **Refund**: Automatic refund after expiry if swap isn't completed

##  Quick Start

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Stacks Wallet](https://wallet.hiro.so/) or compatible wallet
- Node.js and npm (for frontend development)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/jenny0965/SwapStack.git
   cd swapstack
   ```

2. **Initialize Clarinet project**
   ```bash
   clarinet integrate
   ```

3. **Run tests**
   ```bash
   clarinet test
   ```

4. **Deploy locally**
   ```bash
   clarinet deploy --devnet
   ```

### Contract Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet (when ready)
clarinet deploy --mainnet
```

##  Smart Contract Functions

### Core Swap Functions

#### `initiate-swap`
Creates a new cross-chain atomic swap
```clarity
(initiate-swap recipient amount token-contract hash-lock expiry-blocks target-chain)
```

#### `complete-swap`
Completes a swap by revealing the secret
```clarity
(complete-swap swap-id secret)
```

#### `refund-swap`
Refunds a swap after expiry
```clarity
(refund-swap swap-id)
```

### User Functions

#### `deposit`
Deposit tokens to user balance
```clarity
(deposit amount token-contract)
```

#### `withdraw`
Withdraw tokens from user balance
```clarity
(withdraw amount token-contract)
```

### Read-Only Functions

- `get-swap(swap-id)` - Get swap details
- `get-user-balance(user, token)` - Get user's token balance
- `get-swap-count()` - Get total number of swaps
- `is-token-supported(token)` - Check if token is supported

##  Usage Examples

### JavaScript SDK Integration

```javascript
import { SwapStackSDK } from '@swapstack/sdk';

const sdk = new SwapStackSDK({
  network: 'testnet',
  contractAddress: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.swapstack'
});

// Initiate a cross-chain swap
const swapTx = await sdk.initiateSwap({
  recipient: 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7',
  amount: 1000000, // 1 STX
  tokenContract: 'SP466FNC0P7JWTNM2R9T199QRZN1MYEDTAR0KP27.miamicoin-token',
  hashLock: '0x1234...', // SHA256 hash of secret
  expiryBlocks: 144, // 24 hours
  targetChain: 'bitcoin'
});

// Complete swap with secret
const completeTx = await sdk.completeSwap(swapId, secret);
```

### CLI Usage

```bash
# Check swap status
clarinet console --testnet
>> (contract-call? .swapstack get-swap u1)

# Initiate swap
>> (contract-call? .swapstack initiate-swap 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1000000 .token-contract 0x1234... u144 "bitcoin")
```

##  Security

### Audit Status
- [ ] Internal security review
- [ ] External audit (planned)
- [ ] Bug bounty program (planned)

### Security Features
- Hash time-locked contracts (HTLC)
- Automatic refund mechanisms
- Multi-signature admin functions
- Rate limiting and validation
- Comprehensive error handling

### Best Practices
- Always verify hash-locks before completing swaps
- Use appropriate expiry times (24-48 hours recommended)
- Test on testnet before mainnet deployment
- Keep secrets secure until swap completion

##  Economics

- **Protocol Fee**: 0.25% (adjustable by governance)
- **Gas Optimization**: Efficient contract design minimizes transaction costs
- **Fee Distribution**: Collected fees support protocol development

##  Roadmap

### Phase 1 (Current)
- [ ] Core atomic swap functionality
- [ ] STX and SIP-010 token support
- [] Basic web interface
- [ ] Comprehensive testing

### Phase 2
- [ ] Bitcoin Lightning Network integration
- [ ] Multi-hop swaps
- [ ] Liquidity pools
- [ ] Mobile app

### Phase 3
- [ ] Cross-chain bridge protocols
- [ ] Governance token
- [ ] Advanced trading features
- [ ] Institutional tools