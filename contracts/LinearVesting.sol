// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

interface IERC20Minimal {
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 value) external returns (bool);
}

/// @title LinearVesting — time-locked linear release for one beneficiary
/// @notice Used for the Team allocation (5M DIGP, 12 months) and the
///         Marketing allocation (10M DIGP, 12-month linear vesting).
///         Tokens vest linearly from `start` over `duration`; anyone may
///         call `release()`, but funds can only ever go to `beneficiary`.
///         There is no owner and no way to shorten the schedule. The
///         beneficiary may extend the schedule (never shorten it), in line
///         with the published rule that lock schedules may only be extended.
/// @dev    The contract vests whatever token balance it holds, based on the
///         total ever received (current balance + already released), so it
///         must be funded once at deployment and not topped up later.
contract LinearVesting {
    IERC20Minimal public immutable token;
    address public immutable beneficiary;
    uint256 public immutable start;
    uint256 public duration;
    uint256 public released;

    event Released(uint256 amount);
    event DurationExtended(uint256 newDuration);

    error ZeroAddress();
    error ZeroDuration();
    error NotBeneficiary();
    error ExtensionTooShort();
    error TransferFailed();

    constructor(address token_, address beneficiary_, uint256 start_, uint256 duration_) {
        if (token_ == address(0) || beneficiary_ == address(0)) revert ZeroAddress();
        if (duration_ == 0) revert ZeroDuration();
        token = IERC20Minimal(token_);
        beneficiary = beneficiary_;
        start = start_;
        duration = duration_;
    }

    /// @notice Total amount vested at the current time.
    function vestedAmount() public view returns (uint256) {
        uint256 total = token.balanceOf(address(this)) + released;
        if (block.timestamp < start) return 0;
        uint256 elapsed = block.timestamp - start;
        if (elapsed >= duration) return total;
        return (total * elapsed) / duration;
    }

    /// @notice Amount that can be released right now.
    function releasable() public view returns (uint256) {
        return vestedAmount() - released;
    }

    /// @notice Release all currently vested tokens to the beneficiary.
    function release() external {
        uint256 amount = releasable();
        if (amount == 0) return;
        released += amount;
        if (!token.transfer(beneficiary, amount)) revert TransferFailed();
        emit Released(amount);
    }

    /// @notice Extend the vesting duration. Shortening is impossible.
    function extendDuration(uint256 newDuration) external {
        if (msg.sender != beneficiary) revert NotBeneficiary();
        if (newDuration <= duration) revert ExtensionTooShort();
        duration = newDuration;
        emit DurationExtended(newDuration);
    }
}
