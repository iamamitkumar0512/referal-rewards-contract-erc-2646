# Profit Vault - Referral Rewards System

A Foundry-based smart contract system for tracking vault profits and shareholder distributions, designed for referral reward systems.

## Overview

This project contains two main contracts:

1. **MockERC20**: A simple ERC20 token for testing
2. **ProfitVault**: An ERC4626-compliant vault with profit tracking functionality

### Key Features

- **Standard ERC4626 Vault**: Full compliance with ERC4626 standard for tokenized vaults
- **Profit Deposits**: Special `depositProfit()` function that adds value without minting shares
- **Event Tracking**: Comprehensive events for subgraph indexing
  - `ProfitDeposited`: Basic profit deposit information
  - `ProfitSnapshot`: Complete vault state snapshot
  - `ShareholderSnapshot`: Individual shareholder positions and profit allocation
- **Shareholder Management**: Track all shareholders and their positions

## Project Structure

```
referal-rewards/
├── src/
│   ├── MockERC20.sol       # ERC20 token for testing
│   └── ProfitVault.sol     # ERC4626 vault with profit tracking
├── test/
│   └── ProfitVault.t.sol   # Comprehensive test suite
├── script/
│   ├── Deploy.s.sol        # Production deployment script
│   └── DeployLocal.s.sol   # Local/Anvil deployment script
└── foundry.toml            # Foundry configuration
```

## Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation) installed
- Basic understanding of ERC20 and ERC4626 standards

### Install Foundry

```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

## Installation

1. Clone the repository (if applicable) or navigate to the project directory:

```bash
cd referal-rewards
```

2. Install dependencies:

```bash
forge install
```

3. Build the contracts:

```bash
forge build
```

## Testing

Run the comprehensive test suite:

```bash
forge test
```

For verbose output with gas reports:

```bash
forge test -vvv --gas-report
```

To run specific tests:

```bash
forge test --match-test testDepositProfit
```

To see test coverage:

```bash
forge coverage
```

## Deployment

### Option 1: Local Deployment (Anvil)

1. Start Anvil (local Ethereum node):

```bash
anvil
```

This will start a local node at `http://localhost:8545` with 10 pre-funded test accounts.

2. In a new terminal, deploy the contracts:

```bash
forge script script/DeployLocal.s.sol:DeployLocal --rpc-url http://localhost:8545 --broadcast
```

The script will:

- Deploy MockERC20 token
- Deploy ProfitVault
- Mint test tokens to default Anvil accounts
- Print all contract addresses

### Option 2: Testnet/Mainnet Deployment

1. Create a `.env` file in the project root:

```bash
PRIVATE_KEY=your_private_key_here
RPC_URL=your_rpc_url_here
ETHERSCAN_API_KEY=your_etherscan_api_key_here
```

2. Load environment variables:

```bash
source .env
```

3. Deploy to testnet (e.g., Sepolia):

```bash
forge script script/Deploy.s.sol:Deploy \
    --rpc-url $RPC_URL \
    --broadcast \
    --verify
```

4. For other networks, update the RPC_URL:
   - **Sepolia**: `https://sepolia.infura.io/v3/YOUR_INFURA_KEY`
   - **Arbitrum Sepolia**: `https://sepolia-rollup.arbitrum.io/rpc`
   - **Base Sepolia**: `https://sepolia.base.org`
   - **Polygon Mumbai**: `https://rpc-mumbai.maticvigil.com`

## How It Works

### Standard Deposits (ERC4626)

Users deposit assets and receive shares representing their portion of the vault:

```solidity
// User approves vault
token.approve(vaultAddress, amount);

// User deposits and receives shares
vault.deposit(amount, recipient);
```

### Profit Deposits

Anyone can deposit profit to the vault, which increases the value of existing shares without minting new ones:

```solidity
// Approve profit amount
token.approve(vaultAddress, profitAmount);

// Deposit profit
vault.depositProfit(profitAmount);
```

When profit is deposited, three types of events are emitted:

1. **ProfitDeposited**: Basic information about the profit deposit
2. **ProfitSnapshot**: Complete state of the vault (total shares, total assets)
3. **ShareholderSnapshot**: For each shareholder - their shares, percentage, and profit share

### Events for Subgraph

The vault emits detailed events perfect for indexing:

```solidity
event ProfitDeposited(
    address indexed depositor,
    uint256 assets,
    uint256 timestamp
);

event ProfitSnapshot(
    address indexed depositor,
    uint256 assets,
    uint256 totalShares,
    uint256 totalAssets,
    uint256 timestamp
);

event ShareholderSnapshot(
    address indexed shareholder,
    uint256 shares,
    uint256 sharePercentage,  // in basis points (10000 = 100%)
    uint256 profitShare
);
```

## Usage Examples

### Example 1: Basic Flow

```solidity
// 1. Deploy contracts
MockERC20 token = new MockERC20("USD Coin", "USDC", 6);
ProfitVault vault = new ProfitVault(token, "USDC Vault", "vUSDC");

// 2. Alice deposits 1000 tokens
token.mint(alice, 1000e6);
token.approve(address(vault), 1000e6);
vault.deposit(1000e6, alice);

// 3. Bob deposits 2000 tokens
token.mint(bob, 2000e6);
token.approve(address(vault), 2000e6);
vault.deposit(2000e6, bob);

// 4. Someone deposits 300 tokens as profit
token.mint(profitDepositor, 300e6);
token.approve(address(vault), 300e6);
vault.depositProfit(300e6);

// Now:
// - Alice has 1000 shares worth 1100 tokens (1000 + 100 profit)
// - Bob has 2000 shares worth 2200 tokens (2000 + 200 profit)
```

### Example 2: Checking Shareholder Info

```solidity
// Get shareholder information
(uint256 shares, uint256 assets, uint256 percentage) =
    vault.getShareholderInfo(alice);

// shares: Number of shares Alice holds
// assets: Current value of those shares in underlying tokens
// percentage: Alice's percentage of total shares (in basis points)
```

### Example 3: Getting All Shareholders

```solidity
address[] memory shareholders = vault.getShareholders();

for (uint i = 0; i < shareholders.length; i++) {
    (uint256 shares, uint256 assets, uint256 percentage) =
        vault.getShareholderInfo(shareholders[i]);

    console.log("Shareholder:", shareholders[i]);
    console.log("Shares:", shares);
    console.log("Assets:", assets);
    console.log("Percentage:", percentage / 100, ".", percentage % 100, "%");
}
```

## Interacting with Deployed Contracts

### Using Cast (Foundry's CLI tool)

After deployment, you can interact with contracts using `cast`:

```bash
# Get vault total assets
cast call $VAULT_ADDRESS "totalAssets()" --rpc-url $RPC_URL

# Get vault total supply
cast call $VAULT_ADDRESS "totalSupply()" --rpc-url $RPC_URL

# Get shareholder info
cast call $VAULT_ADDRESS "getShareholderInfo(address)" $USER_ADDRESS --rpc-url $RPC_URL

# Approve vault to spend tokens
cast send $TOKEN_ADDRESS "approve(address,uint256)" $VAULT_ADDRESS $AMOUNT \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY

# Deposit to vault
cast send $VAULT_ADDRESS "deposit(uint256,address)" $AMOUNT $RECIPIENT \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY

# Deposit profit
cast send $VAULT_ADDRESS "depositProfit(uint256)" $PROFIT_AMOUNT \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY
```

## Subgraph Integration

The events emitted by ProfitVault are designed for easy subgraph indexing:

### Key Entities to Track

1. **Vault Entity**

   - Total assets
   - Total shares
   - Total profit deposited
   - Number of shareholders

2. **Shareholder Entity**

   - Address
   - Current shares
   - Current assets
   - Historical deposits/withdrawals

3. **ProfitDeposit Entity**

   - Timestamp
   - Amount
   - Depositor
   - Vault state snapshot

4. **ShareholderSnapshot Entity**
   - Timestamp
   - Shareholder
   - Shares at time of snapshot
   - Percentage ownership
   - Profit share received

### Example Subgraph Schema

```graphql
type Vault @entity {
  id: ID!
  address: Bytes!
  totalAssets: BigInt!
  totalShares: BigInt!
  totalProfitDeposited: BigInt!
  shareholders: [Shareholder!]! @derivedFrom(field: "vault")
  profitDeposits: [ProfitDeposit!]! @derivedFrom(field: "vault")
}

type Shareholder @entity {
  id: ID!
  address: Bytes!
  vault: Vault!
  shares: BigInt!
  assets: BigInt!
  snapshots: [ShareholderSnapshot!]! @derivedFrom(field: "shareholder")
}

type ProfitDeposit @entity {
  id: ID!
  vault: Vault!
  depositor: Bytes!
  amount: BigInt!
  totalSharesAtTime: BigInt!
  totalAssetsAfter: BigInt!
  timestamp: BigInt!
  snapshots: [ShareholderSnapshot!]! @derivedFrom(field: "profitDeposit")
}

type ShareholderSnapshot @entity {
  id: ID!
  profitDeposit: ProfitDeposit!
  shareholder: Shareholder!
  shares: BigInt!
  sharePercentage: BigInt!
  profitShare: BigInt!
  timestamp: BigInt!
}
```

## Gas Optimization Notes

- The `depositProfit` function iterates through all shareholders to emit events
- For vaults with many shareholders (>100), consider batching or using an off-chain indexing solution
- The shareholder array is not cleaned up when balances reach zero (by design, for historical tracking)

## Security Considerations

1. **Profit Deposits**: Anyone can call `depositProfit()`. Ensure proper access control if needed.
2. **Shareholder Tracking**: The shareholder array grows over time. Monitor gas costs for large vaults.
3. **Standard ERC4626 Risks**: Inflation attacks are mitigated by OpenZeppelin's implementation.

## Testing Checklist

Before deployment, ensure all tests pass:

- [x] Basic ERC20 functionality
- [x] Basic ERC4626 deposit/withdraw
- [x] Profit deposit without shares
- [x] Profit deposit with shareholders
- [x] Event emissions
- [x] Share value increases after profit
- [x] Multiple deposits and withdrawals
- [x] Shareholder tracking
- [x] Edge cases (zero amounts, etc.)

## Troubleshooting

### Build Errors

If you encounter build errors:

```bash
forge clean
forge build
```

### Test Failures

Run tests with maximum verbosity:

```bash
forge test -vvvv
```

### Deployment Issues

1. Ensure you have enough ETH for gas
2. Check that your RPC URL is correct
3. Verify PRIVATE_KEY is properly set
4. For Anvil, make sure it's running before deploying

## License

MIT

## Contributing

Contributions are welcome! Please ensure all tests pass before submitting PRs.

## Support

For issues and questions:

1. Check the test suite for usage examples
2. Review Foundry documentation: https://book.getfoundry.sh/
3. Review OpenZeppelin ERC4626: https://docs.openzeppelin.com/contracts/4.x/erc4626

## Acknowledgments

- Built with [Foundry](https://getfoundry.sh/)
- Uses [OpenZeppelin Contracts](https://github.com/OpenZeppelin/openzeppelin-contracts)
- Implements [ERC4626](https://eips.ethereum.org/EIPS/eip-4626) standard
