// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ERC4626} from "@openzeppelin/contracts/token/ERC20/extensions/ERC4626.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/**
 * @title ProfitVault
 * @notice An ERC4626 vault with profit tracking functionality for referral systems
 * @dev Extends ERC4626 with a depositProfit function that increases vault value without minting shares
 */
contract ProfitVault is ERC4626 {
    /// @notice Emitted when profit is deposited into the vault
    /// @param depositor Address that deposited the profit
    /// @param assets Amount of assets deposited as profit
    /// @param timestamp Timestamp of the profit deposit
    event ProfitDeposited(
        address indexed depositor,
        uint256 assets,
        uint256 timestamp
    );

    /// @notice Emitted when profit is deposited, including snapshot of all shareholders
    /// @param depositor Address that deposited the profit
    /// @param assets Amount of assets deposited as profit
    /// @param totalShares Total shares in the vault at the time of profit deposit
    /// @param totalAssets Total assets in the vault after profit deposit
    /// @param timestamp Timestamp of the profit deposit
    event ProfitSnapshot(
        address indexed depositor,
        uint256 assets,
        uint256 totalShares,
        uint256 totalAssets,
        uint256 timestamp
    );

    /// @notice Emitted for each shareholder when profit is deposited
    /// @param shareholder Address of the shareholder
    /// @param shares Amount of shares held by the shareholder
    /// @param sharePercentage Percentage of total shares held (in basis points, 10000 = 100%)
    /// @param profitShare Amount of profit attributed to this shareholder
    event ShareholderSnapshot(
        address indexed shareholder,
        uint256 shares,
        uint256 sharePercentage,
        uint256 profitShare
    );

    /// @notice Array to track all shareholders
    address[] private shareholders;
    
    /// @notice Mapping to track if an address is a shareholder
    mapping(address => bool) private isShareholder;

    /**
     * @notice Constructor to create the ProfitVault
     * @param asset_ The underlying ERC20 asset
     * @param name_ The name of the vault shares token
     * @param symbol_ The symbol of the vault shares token
     */
    constructor(
        IERC20 asset_,
        string memory name_,
        string memory symbol_
    ) ERC4626(asset_) ERC20(name_, symbol_) {}

    /**
     * @notice Deposit profit into the vault without minting shares
     * @dev This function increases the vault's assets without changing share supply,
     *      thereby increasing the value per share for all existing shareholders
     * @param assets Amount of underlying asset to deposit as profit
     */
    function depositProfit(uint256 assets) external {
        require(assets > 0, "ProfitVault: cannot deposit zero profit");
        
        uint256 totalShares = totalSupply();
        
        // Transfer assets from depositor to vault
        SafeERC20.safeTransferFrom(
            IERC20(asset()),
            msg.sender,
            address(this),
            assets
        );

        uint256 totalAssetsAfter = totalAssets();

        // Emit main profit events
        emit ProfitDeposited(msg.sender, assets, block.timestamp);
        emit ProfitSnapshot(
            msg.sender,
            assets,
            totalShares,
            totalAssetsAfter,
            block.timestamp
        );

        // Emit shareholder snapshots if there are shares
        if (totalShares > 0) {
            for (uint256 i = 0; i < shareholders.length; i++) {
                address shareholder = shareholders[i];
                uint256 shares = balanceOf(shareholder);
                
                if (shares > 0) {
                    // Calculate share percentage in basis points (10000 = 100%)
                    uint256 sharePercentage = (shares * 10000) / totalShares;
                    
                    // Calculate profit share for this shareholder
                    uint256 profitShare = (assets * shares) / totalShares;
                    
                    emit ShareholderSnapshot(
                        shareholder,
                        shares,
                        sharePercentage,
                        profitShare
                    );
                }
            }
        }
    }

    /**
     * @notice Get all shareholders with non-zero balance
     * @return Array of shareholder addresses
     */
    function getShareholders() external view returns (address[] memory) {
        // Count shareholders with non-zero balance
        uint256 count = 0;
        for (uint256 i = 0; i < shareholders.length; i++) {
            if (balanceOf(shareholders[i]) > 0) {
                count++;
            }
        }

        // Create array of active shareholders
        address[] memory activeShareholders = new address[](count);
        uint256 index = 0;
        for (uint256 i = 0; i < shareholders.length; i++) {
            if (balanceOf(shareholders[i]) > 0) {
                activeShareholders[index] = shareholders[i];
                index++;
            }
        }

        return activeShareholders;
    }

    /**
     * @notice Get the number of shareholders
     * @return Number of shareholders (including those with zero balance)
     */
    function getShareholderCount() external view returns (uint256) {
        return shareholders.length;
    }

    /**
     * @notice Override transfer to track shareholders
     */
    function _update(
        address from,
        address to,
        uint256 value
    ) internal virtual override {
        super._update(from, to, value);

        // Add new shareholder if they don't exist and are receiving tokens
        if (to != address(0) && !isShareholder[to] && balanceOf(to) > 0) {
            shareholders.push(to);
            isShareholder[to] = true;
        }
    }

    /**
     * @notice Get the share information for a specific shareholder
     * @param shareholder Address of the shareholder
     * @return shares Amount of shares held
     * @return assets Amount of assets the shares represent
     * @return sharePercentage Percentage of total shares (in basis points)
     */
    function getShareholderInfo(address shareholder)
        external
        view
        returns (
            uint256 shares,
            uint256 assets,
            uint256 sharePercentage
        )
    {
        shares = balanceOf(shareholder);
        assets = convertToAssets(shares);
        
        uint256 totalShares = totalSupply();
        if (totalShares > 0) {
            sharePercentage = (shares * 10000) / totalShares;
        } else {
            sharePercentage = 0;
        }
    }
}

