// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {MockERC20} from "../src/MockERC20.sol";
import {ProfitVault} from "../src/ProfitVault.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title Deploy
 * @notice Deployment script for MockERC20 and ProfitVault
 * @dev Run with: forge script script/Deploy.s.sol:Deploy --rpc-url <your_rpc_url> --broadcast
 */
contract Deploy is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.startBroadcast(deployerPrivateKey);

        // Deploy MockERC20
        MockERC20 token = new MockERC20(
            "Test USDC",
            "USDC",
            6
        );

        console.log("MockERC20 deployed at:", address(token));

        // Deploy ProfitVault
        ProfitVault vault = new ProfitVault(
            IERC20(address(token)),
            "USDC Vault",
            "vUSDC"
        );

        console.log("ProfitVault deployed at:", address(vault));

        // Mint some tokens to the deployer for testing
        token.mint(msg.sender, 1_000_000 * 10**6); // 1M USDC
        console.log("Minted 1,000,000 USDC to deployer");

        vm.stopBroadcast();

        // Log deployment info
        console.log("\n=== Deployment Summary ===");
        console.log("Token Address:", address(token));
        console.log("Token Name:", token.name());
        console.log("Token Symbol:", token.symbol());
        console.log("\nVault Address:", address(vault));
        console.log("Vault Name:", vault.name());
        console.log("Vault Symbol:", vault.symbol());
        console.log("Underlying Asset:", address(vault.asset()));
    }
}

