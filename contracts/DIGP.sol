// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/// @title DIGP — DigPay utility token (BEP-20, BNB Smart Chain)
/// @notice Fixed supply of 100,000,000 DIGP, minted once in the constructor
///         to the six allocation addresses defined in the DigPay blueprint.
///         There is no mint function, no owner, no pause, no blacklist and
///         no transfer tax: after deployment the token rules cannot change.
/// @dev    Draft for audit preparation. Do not deploy to mainnet before the
///         company (PT) is established, an independent audit is complete,
///         and every allocation address below is a verified wallet or
///         vesting/lock contract controlled by a multisig.
contract DIGP {
    string public constant name = "DigPay";
    string public constant symbol = "DIGP";
    uint8 public constant decimals = 18;

    /// @notice Total fixed supply: 100,000,000 DIGP (18 decimals).
    uint256 public constant TOTAL_SUPPLY = 100_000_000 * 10 ** 18;

    // Allocation amounts (blueprint, locked 7-8 Dec 2026). Sum = TOTAL_SUPPLY.
    uint256 public constant MINING_ALLOCATION = 50_000_000 * 10 ** 18; // 50%
    uint256 public constant LP_ALLOCATION = 15_000_000 * 10 ** 18; // 15%
    uint256 public constant TREASURY_ALLOCATION = 10_000_000 * 10 ** 18; // 10%
    uint256 public constant MARKETING_ALLOCATION = 10_000_000 * 10 ** 18; // 10%
    uint256 public constant TEAM_ALLOCATION = 5_000_000 * 10 ** 18; // 5%
    uint256 public constant PAYMENT_RESERVE_ALLOCATION = 10_000_000 * 10 ** 18; // 10%

    uint256 public totalSupply;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    error ZeroAddress();
    error InsufficientBalance();
    error InsufficientAllowance();

    /// @param miningPool      Wallet/contract holding mining rewards (50M).
    /// @param liquidityPool   Wallet that will seed DEX liquidity (15M).
    /// @param treasury        Treasury multisig (10M, spending-policy governed).
    /// @param marketingVesting Marketing vesting contract (10M, 12-month linear).
    /// @param teamVesting     Team vesting contract (5M, 12-month vesting).
    /// @param paymentReserve  Payment-ecosystem reserve wallet (10M).
    constructor(
        address miningPool,
        address liquidityPool,
        address treasury,
        address marketingVesting,
        address teamVesting,
        address paymentReserve
    ) {
        _mint(miningPool, MINING_ALLOCATION);
        _mint(liquidityPool, LP_ALLOCATION);
        _mint(treasury, TREASURY_ALLOCATION);
        _mint(marketingVesting, MARKETING_ALLOCATION);
        _mint(teamVesting, TEAM_ALLOCATION);
        _mint(paymentReserve, PAYMENT_RESERVE_ALLOCATION);
        // totalSupply now equals TOTAL_SUPPLY; no further minting is possible.
    }

    function transfer(address to, uint256 value) external returns (bool) {
        _transfer(msg.sender, to, value);
        return true;
    }

    function approve(address spender, uint256 value) external returns (bool) {
        if (spender == address(0)) revert ZeroAddress();
        allowance[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) external returns (bool) {
        uint256 allowed = allowance[from][msg.sender];
        if (allowed != type(uint256).max) {
            if (allowed < value) revert InsufficientAllowance();
            unchecked {
                allowance[from][msg.sender] = allowed - value;
            }
        }
        _transfer(from, to, value);
        return true;
    }

    function _transfer(address from, address to, uint256 value) internal {
        if (to == address(0)) revert ZeroAddress();
        uint256 fromBalance = balanceOf[from];
        if (fromBalance < value) revert InsufficientBalance();
        unchecked {
            balanceOf[from] = fromBalance - value;
            balanceOf[to] += value;
        }
        emit Transfer(from, to, value);
    }

    function _mint(address to, uint256 value) internal {
        if (to == address(0)) revert ZeroAddress();
        totalSupply += value;
        unchecked {
            balanceOf[to] += value;
        }
        emit Transfer(address(0), to, value);
    }
}
