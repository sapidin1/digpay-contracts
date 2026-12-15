// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

interface IERC20Lockable {
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 value) external returns (bool);
}

/// @title LPLock — 24-month lock for DEX liquidity-provider (LP) tokens
/// @notice After DIGP is listed on a DEX, the LP tokens received for seeding
///         liquidity are deposited here and cannot be withdrawn until
///         `unlockTime` (24 months from listing), giving publicly verifiable
///         lock proof. Only the beneficiary can withdraw, only after the
///         unlock time, and the lock may only be extended, never shortened.
/// @dev    Works for any ERC-20/BEP-20 LP token. Depositing is a plain
///         transfer of LP tokens to this contract's address; the lock terms
///         are fixed at deployment, before the deposit is made.
contract LPLock {
    IERC20Lockable public immutable lpToken;
    address public immutable beneficiary;
    uint256 public unlockTime;

    event Withdrawn(uint256 amount);
    event LockExtended(uint256 newUnlockTime);

    error ZeroAddress();
    error UnlockInPast();
    error StillLocked();
    error NotBeneficiary();
    error ExtensionTooShort();
    error TransferFailed();

    constructor(address lpToken_, address beneficiary_, uint256 unlockTime_) {
        if (lpToken_ == address(0) || beneficiary_ == address(0)) revert ZeroAddress();
        if (unlockTime_ <= block.timestamp) revert UnlockInPast();
        lpToken = IERC20Lockable(lpToken_);
        beneficiary = beneficiary_;
        unlockTime = unlockTime_;
    }

    /// @notice LP tokens currently held in the lock.
    function lockedBalance() external view returns (uint256) {
        return lpToken.balanceOf(address(this));
    }

    /// @notice Withdraw all LP tokens to the beneficiary after unlock time.
    function withdraw() external {
        if (msg.sender != beneficiary) revert NotBeneficiary();
        if (block.timestamp < unlockTime) revert StillLocked();
        uint256 amount = lpToken.balanceOf(address(this));
        if (amount == 0) return;
        if (!lpToken.transfer(beneficiary, amount)) revert TransferFailed();
        emit Withdrawn(amount);
    }

    /// @notice Extend the lock. Shortening is impossible.
    function extendLock(uint256 newUnlockTime) external {
        if (msg.sender != beneficiary) revert NotBeneficiary();
        if (newUnlockTime <= unlockTime) revert ExtensionTooShort();
        unlockTime = newUnlockTime;
        emit LockExtended(newUnlockTime);
    }
}
