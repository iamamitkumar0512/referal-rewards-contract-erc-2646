// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {MockERC20} from "../src/MockERC20.sol";
import {ProfitVault} from "../src/ProfitVault.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract ProfitVaultTest is Test {
    MockERC20 public asset;
    ProfitVault public vault;

    address public alice = address(0x1);
    address public bob = address(0x2);
    address public charlie = address(0x3);
    address public profitDepositor = address(0x4);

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
        uint256 sharePercentage,
        uint256 profitShare
    );

    function setUp() public {
        // Deploy MockERC20
        asset = new MockERC20("Test Token", "TEST", 18);

        // Deploy ProfitVault
        vault = new ProfitVault(
            IERC20(address(asset)),
            "Vault Shares",
            "vTEST"
        );

        // Mint tokens to users
        asset.mint(alice, 1000 ether);
        asset.mint(bob, 1000 ether);
        asset.mint(charlie, 1000 ether);
        asset.mint(profitDepositor, 10000 ether);

        // Approve vault for all users
        vm.prank(alice);
        asset.approve(address(vault), type(uint256).max);

        vm.prank(bob);
        asset.approve(address(vault), type(uint256).max);

        vm.prank(charlie);
        asset.approve(address(vault), type(uint256).max);

        vm.prank(profitDepositor);
        asset.approve(address(vault), type(uint256).max);
    }

    function testMockERC20Deployment() public {
        assertEq(asset.name(), "Test Token");
        assertEq(asset.symbol(), "TEST");
        assertEq(asset.decimals(), 18);
    }

    function testVaultDeployment() public {
        assertEq(vault.name(), "Vault Shares");
        assertEq(vault.symbol(), "vTEST");
        assertEq(address(vault.asset()), address(asset));
        assertEq(vault.totalSupply(), 0);
        assertEq(vault.totalAssets(), 0);
    }

    function testBasicDeposit() public {
        uint256 depositAmount = 100 ether;

        vm.prank(alice);
        uint256 shares = vault.deposit(depositAmount, alice);

        assertEq(shares, depositAmount); // 1:1 for first deposit
        assertEq(vault.balanceOf(alice), depositAmount);
        assertEq(vault.totalSupply(), depositAmount);
        assertEq(vault.totalAssets(), depositAmount);
    }

    function testMultipleDeposits() public {
        // Alice deposits
        vm.prank(alice);
        vault.deposit(100 ether, alice);

        // Bob deposits
        vm.prank(bob);
        vault.deposit(200 ether, bob);

        // Charlie deposits
        vm.prank(charlie);
        vault.deposit(300 ether, charlie);

        assertEq(vault.balanceOf(alice), 100 ether);
        assertEq(vault.balanceOf(bob), 200 ether);
        assertEq(vault.balanceOf(charlie), 300 ether);
        assertEq(vault.totalSupply(), 600 ether);
        assertEq(vault.totalAssets(), 600 ether);
    }

    function testDepositProfitWithNoShares() public {
        uint256 profitAmount = 50 ether;

        // Profit deposit should work even with no shareholders
        vm.expectEmit(true, false, false, true);
        emit ProfitDeposited(profitDepositor, profitAmount, block.timestamp);

        vm.prank(profitDepositor);
        vault.depositProfit(profitAmount);

        assertEq(vault.totalAssets(), profitAmount);
        assertEq(vault.totalSupply(), 0); // No shares minted
    }

    function testDepositProfitWithShareholders() public {
        // Alice and Bob deposit
        vm.prank(alice);
        vault.deposit(100 ether, alice);

        vm.prank(bob);
        vault.deposit(200 ether, bob);

        uint256 totalSharesBefore = vault.totalSupply();
        uint256 totalAssetsBefore = vault.totalAssets();

        // Deposit profit
        uint256 profitAmount = 150 ether;

        vm.expectEmit(true, false, false, true);
        emit ProfitDeposited(profitDepositor, profitAmount, block.timestamp);

        vm.prank(profitDepositor);
        vault.depositProfit(profitAmount);

        // Verify shares didn't change
        assertEq(vault.totalSupply(), totalSharesBefore);

        // Verify assets increased by profit
        assertEq(vault.totalAssets(), totalAssetsBefore + profitAmount);

        // Verify share value increased
        assertGt(vault.convertToAssets(100 ether), 100 ether);
    }

    function testDepositProfitEmitsEvents() public {
        // Setup shareholders
        vm.prank(alice);
        vault.deposit(100 ether, alice);

        vm.prank(bob);
        vault.deposit(200 ether, bob);

        uint256 profitAmount = 90 ether;
        uint256 totalShares = vault.totalSupply();

        // Expect ProfitDeposited event
        vm.expectEmit(true, false, false, true);
        emit ProfitDeposited(profitDepositor, profitAmount, block.timestamp);

        // Expect ProfitSnapshot event
        vm.expectEmit(true, false, false, true);
        emit ProfitSnapshot(
            profitDepositor,
            profitAmount,
            totalShares,
            390 ether, // 300 + 90
            block.timestamp
        );

        // Expect ShareholderSnapshot events for Alice (33.33% of profit = 30 ether)
        vm.expectEmit(true, false, false, true);
        emit ShareholderSnapshot(
            alice,
            100 ether,
            3333, // 33.33% in basis points
            30 ether
        );

        // Expect ShareholderSnapshot events for Bob (66.67% of profit = 60 ether)
        vm.expectEmit(true, false, false, true);
        emit ShareholderSnapshot(
            bob,
            200 ether,
            6666, // 66.66% in basis points
            60 ether
        );

        vm.prank(profitDepositor);
        vault.depositProfit(profitAmount);
    }

    function testProfitIncreasesShareValue() public {
        // Alice deposits 100
        vm.prank(alice);
        vault.deposit(100 ether, alice);

        uint256 sharesBefore = vault.balanceOf(alice);
        uint256 assetValueBefore = vault.convertToAssets(sharesBefore);

        // Deposit profit
        vm.prank(profitDepositor);
        vault.depositProfit(50 ether);

        uint256 sharesAfter = vault.balanceOf(alice);
        uint256 assetValueAfter = vault.convertToAssets(sharesAfter);

        // Shares should remain the same
        assertEq(sharesBefore, sharesAfter);

        // Asset value should increase (within 1 wei for rounding)
        assertApproxEqAbs(assetValueAfter, assetValueBefore + 50 ether, 1);
    }

    function testGetShareholders() public {
        // Initially no shareholders
        address[] memory shareholders = vault.getShareholders();
        assertEq(shareholders.length, 0);

        // Alice deposits
        vm.prank(alice);
        vault.deposit(100 ether, alice);

        shareholders = vault.getShareholders();
        assertEq(shareholders.length, 1);
        assertEq(shareholders[0], alice);

        // Bob deposits
        vm.prank(bob);
        vault.deposit(200 ether, bob);

        shareholders = vault.getShareholders();
        assertEq(shareholders.length, 2);
        assertEq(shareholders[0], alice);
        assertEq(shareholders[1], bob);
    }

    function testGetShareholderInfo() public {
        // Alice deposits
        vm.prank(alice);
        vault.deposit(100 ether, alice);

        // Bob deposits
        vm.prank(bob);
        vault.deposit(200 ether, bob);

        (uint256 shares, uint256 assets, uint256 percentage) = vault
            .getShareholderInfo(alice);

        assertEq(shares, 100 ether);
        assertEq(assets, 100 ether);
        assertEq(percentage, 3333); // 33.33% in basis points

        (shares, assets, percentage) = vault.getShareholderInfo(bob);

        assertEq(shares, 200 ether);
        assertEq(assets, 200 ether);
        assertEq(percentage, 6666); // 66.66% in basis points
    }

    function testWithdrawAfterProfit() public {
        // Alice deposits 100
        vm.prank(alice);
        vault.deposit(100 ether, alice);

        // Bob deposits 200
        vm.prank(bob);
        vault.deposit(200 ether, bob);

        // Deposit profit of 150
        vm.prank(profitDepositor);
        vault.depositProfit(150 ether);

        // Total assets = 450 (300 + 150)
        // Alice has 100 shares out of 300 = 33.33% = 150 assets (with rounding)
        // Bob has 200 shares out of 300 = 66.67% = 300 assets

        uint256 aliceAssetsBefore = asset.balanceOf(alice);
        uint256 aliceShares = vault.balanceOf(alice);

        // Alice withdraws all
        vm.prank(alice);
        uint256 assetsReceived = vault.redeem(
            aliceShares,
            alice,
            alice
        );

        // Due to rounding in Solidity, we use approxEqAbs for 1 wei tolerance
        assertApproxEqAbs(assetsReceived, 150 ether, 1); // 100 initial + 50 profit (±1 wei for rounding)
        assertApproxEqAbs(asset.balanceOf(alice), aliceAssetsBefore + 150 ether, 1);
    }

    function testCannotDepositZeroProfit() public {
        vm.prank(profitDepositor);
        vm.expectRevert("ProfitVault: cannot deposit zero profit");
        vault.depositProfit(0);
    }

    function testComplexScenario() public {
        // Alice deposits 100
        vm.prank(alice);
        vault.deposit(100 ether, alice);

        // First profit of 50
        vm.prank(profitDepositor);
        vault.depositProfit(50 ether);

        // Alice now has 100 shares worth 150 assets (within rounding)
        assertApproxEqAbs(vault.convertToAssets(vault.balanceOf(alice)), 150 ether, 1);

        // Bob deposits 150 assets (should get 100 shares because exchange rate is now 1.5:1)
        vm.prank(bob);
        uint256 bobShares = vault.deposit(150 ether, bob);

        // Bob should get 100 shares (150 / 1.5), within rounding tolerance
        assertApproxEqAbs(bobShares, 100 ether, 1);

        // Total: 200 shares, 300 assets

        // Second profit of 100
        vm.prank(profitDepositor);
        vault.depositProfit(100 ether);

        // Total: 200 shares, 400 assets
        // Each share worth 2 assets

        // Alice has 100 shares = 200 assets (100 initial + 100 profit)
        assertApproxEqAbs(vault.convertToAssets(vault.balanceOf(alice)), 200 ether, 1);

        // Bob has 100 shares = 200 assets (150 initial + 50 profit)
        assertApproxEqAbs(vault.convertToAssets(vault.balanceOf(bob)), 200 ether, 1);
    }

    function testShareholderTracking() public {
        // Test that shareholders are tracked correctly
        vm.prank(alice);
        vault.deposit(100 ether, alice);

        assertEq(vault.getShareholderCount(), 1);

        vm.prank(bob);
        vault.deposit(100 ether, bob);

        assertEq(vault.getShareholderCount(), 2);

        // Transfer shares to Charlie
        vm.prank(alice);
        assertTrue(vault.transfer(charlie, 50 ether));

        // Should now have 3 shareholders
        assertEq(vault.getShareholderCount(), 3);
    }

    function testMintAndBurn() public {
        // Test mint function - mint takes shares and returns assets needed
        vm.prank(alice);
        uint256 assetsNeeded = vault.mint(100 ether, alice);

        assertGt(assetsNeeded, 0);
        assertEq(vault.balanceOf(alice), 100 ether);

        // Add profit
        vm.prank(profitDepositor);
        vault.depositProfit(50 ether);

        // Withdraw using redeem
        uint256 aliceShares = vault.balanceOf(alice);
        uint256 expectedAssets = vault.convertToAssets(aliceShares);

        vm.prank(alice);
        uint256 withdrawn = vault.redeem(aliceShares, alice, alice);

        assertApproxEqAbs(withdrawn, expectedAssets, 1);
        assertEq(vault.balanceOf(alice), 0);
    }
}

