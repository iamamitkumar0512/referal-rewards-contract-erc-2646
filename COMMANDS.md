# Common Commands Reference

Quick reference for the most commonly used commands.

## 🔨 Build & Test

```bash
# Build contracts
forge build

# Run all tests
forge test


```

## 🚀 Deploy

### Testnet/Mainnet

```bash
# Set environment variables
export PRIVATE_KEY="your_private_key"
export RPC_URL="your_rpc_url"

# Deploy and verify
forge script script/Deploy.s.sol:Deploy \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify
```

## 🛠️ Development

```bash
# Clean build artifacts
forge clean

# Update dependencies
forge update

# Format code
forge fmt

# Run linter
forge lint

# Generate documentation
forge doc

# Serve documentation locally
forge doc --serve --port 3000
```

## 📝 Verification

```bash
# Verify on Etherscan
forge verify-contract \
  --chain-id 11155111 \
  --compiler-version v0.8.20+commit.a1b79de6 \
  --constructor-args $(cast abi-encode "constructor(address,string,string)" $TOKEN "Vault" "vToken") \
  $VAULT_ADDRESS \
  src/ProfitVault.sol:ProfitVault \
  --etherscan-api-key $ETHERSCAN_API_KEY
```
