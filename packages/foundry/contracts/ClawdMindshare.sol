// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title ClawdMindshare
 * @notice Handles CLAWD boost payments and distribution to contributors.
 *
 *  Projects buy "boosts" in CLAWD to incentivize community visibility.
 *  50% of boost payment is burned (sent to dead address), 50% is held
 *  for distribution to contributors who deliver the boost.
 *
 *  Boost types:
 *    Spark   — 1,000 CLAWD total (500 burned, 500 to contributors)
 *    Blaze   — 5,000 CLAWD total (2,500 burned, 2,500 to contributors)
 *    Inferno — 20,000 CLAWD total (10,000 burned, 10,000 to contributors)
 *
 *  Lifecycle:
 *    1. Buyer calls createBoost(boostType) after approving CLAWD transfer
 *    2. Admin calls fulfillBoost(boostId, contributors[], bps[]) to distribute
 *    3. If unfulfilled after 7 days, buyer can call cancelBoost(boostId) for refund
 *
 *  Who calls fulfillBoost? The project admin (owner). In production this
 *  would be a Vercel cron job with a backend wallet, or a multisig.
 *  The caller pays gas (~$0.001 on Base).
 *
 * @dev Architecture: single contract, no upgradability. Uses SafeERC20
 *      for all CLAWD transfers. CEI pattern throughout.
 */
contract ClawdMindshare is ReentrancyGuard, Ownable {
    using SafeERC20 for IERC20;

    // ─── Types ───────────────────────────────────────────────────────────
    enum BoostType {
        Spark,
        Blaze,
        Inferno
    }

    enum BoostStatus {
        Active,
        Fulfilled,
        Cancelled
    }

    struct Boost {
        uint256 id;
        address buyer;
        BoostType boostType;
        BoostStatus status;
        uint256 totalAmount;
        uint256 distributeAmount;
        uint256 createdAt;
        uint256 fulfilledAt;
    }

    // ─── Constants ───────────────────────────────────────────────────────
    uint256 public constant SPARK_TOTAL = 1_000 ether;
    uint256 public constant BLAZE_TOTAL = 5_000 ether;
    uint256 public constant INFERNO_TOTAL = 20_000 ether;

    uint256 public constant BURN_BPS = 5_000; // 50%
    uint256 public constant BPS_DENOMINATOR = 10_000;

    uint256 public constant CANCEL_DELAY = 7 days;

    address public constant DEAD = address(0x000000000000000000000000000000000000dEaD);

    // ─── State ───────────────────────────────────────────────────────────
    IERC20 public immutable clawd;

    uint256 public nextBoostId;
    mapping(uint256 => Boost) public boosts;
    uint256[] public boostIds;

    // ─── Stats ───────────────────────────────────────────────────────────
    uint256 public totalClawdBurned;
    uint256 public totalClawdDistributed;
    uint256 public totalBoostsCreated;
    uint256 public totalBoostsFulfilled;

    // ─── Events ──────────────────────────────────────────────────────────
    event BoostCreated(
        uint256 indexed boostId,
        address indexed buyer,
        BoostType boostType,
        uint256 totalAmount,
        uint256 timestamp
    );

    event BoostFulfilled(
        uint256 indexed boostId,
        address[] contributors,
        uint256[] amounts
    );

    event BoostCancelled(
        uint256 indexed boostId,
        uint256 refundAmount
    );

    // ─── Errors ──────────────────────────────────────────────────────────
    error InvalidBoostType();
    error BoostNotActive();
    error BoostNotFound();
    error CancelTooEarly();
    error OnlyBuyerCanCancel();
    error ArrayLengthMismatch();
    error BpsExceedsTotal();
    error EmptyContributors();
    error ZeroAddress();

    // ─── Constructor ─────────────────────────────────────────────────────
    constructor(address _clawd, address _owner) Ownable(_owner) {
        require(_clawd != address(0), "Zero CLAWD address");
        clawd = IERC20(_clawd);
    }

    // ─── External Functions ──────────────────────────────────────────────

    /**
     * @notice Create a new boost by paying CLAWD.
     * @dev Buyer must approve this contract for the boost amount first.
     *      50% is burned immediately. 50% is held for distribution.
     * @param boostType 0=Spark, 1=Blaze, 2=Inferno
     */
    function createBoost(BoostType boostType) external nonReentrant {
        uint256 totalAmount = _getBoostAmount(boostType);
        uint256 burnAmount = (totalAmount * BURN_BPS) / BPS_DENOMINATOR;
        uint256 distributeAmount = totalAmount - burnAmount;

        uint256 boostId = nextBoostId++;

        // Effects
        boosts[boostId] = Boost({
            id: boostId,
            buyer: msg.sender,
            boostType: boostType,
            status: BoostStatus.Active,
            totalAmount: totalAmount,
            distributeAmount: distributeAmount,
            createdAt: block.timestamp,
            fulfilledAt: 0
        });
        boostIds.push(boostId);
        totalBoostsCreated++;

        // Interactions — transfer CLAWD from buyer
        clawd.safeTransferFrom(msg.sender, address(this), totalAmount);

        // Burn 50% immediately
        clawd.safeTransfer(DEAD, burnAmount);
        totalClawdBurned += burnAmount;

        emit BoostCreated(boostId, msg.sender, boostType, totalAmount, block.timestamp);
    }

    /**
     * @notice Fulfill a boost by distributing CLAWD to contributors.
     * @dev Only callable by owner (admin). Contributors get paid pro-rata
     *      based on basis points. Total bps must equal 10000.
     * @param boostId The boost to fulfill
     * @param contributors Array of contributor addresses
     * @param bps Array of basis points per contributor (must sum to 10000)
     */
    function fulfillBoost(
        uint256 boostId,
        address[] calldata contributors,
        uint256[] calldata bps
    ) external onlyOwner nonReentrant {
        Boost storage boost = boosts[boostId];
        if (boost.createdAt == 0) revert BoostNotFound();
        if (boost.status != BoostStatus.Active) revert BoostNotActive();
        if (contributors.length == 0) revert EmptyContributors();
        if (contributors.length != bps.length) revert ArrayLengthMismatch();

        // Validate bps sum to 10000
        uint256 totalBps;
        for (uint256 i = 0; i < bps.length; i++) {
            if (contributors[i] == address(0)) revert ZeroAddress();
            totalBps += bps[i];
        }
        if (totalBps != BPS_DENOMINATOR) revert BpsExceedsTotal();

        // Effects
        boost.status = BoostStatus.Fulfilled;
        boost.fulfilledAt = block.timestamp;
        totalBoostsFulfilled++;

        // Calculate and distribute
        uint256 distributeAmount = boost.distributeAmount;
        uint256[] memory amounts = new uint256[](contributors.length);
        uint256 distributed;

        for (uint256 i = 0; i < contributors.length; i++) {
            if (i == contributors.length - 1) {
                // Last contributor gets remainder to avoid dust
                amounts[i] = distributeAmount - distributed;
            } else {
                amounts[i] = (distributeAmount * bps[i]) / BPS_DENOMINATOR;
                distributed += amounts[i];
            }
        }

        // Interactions — distribute to each contributor
        for (uint256 i = 0; i < contributors.length; i++) {
            clawd.safeTransfer(contributors[i], amounts[i]);
        }
        totalClawdDistributed += distributeAmount;

        emit BoostFulfilled(boostId, contributors, amounts);
    }

    /**
     * @notice Cancel an unfulfilled boost after 7 days and refund the buyer.
     * @dev Only the original buyer can cancel. Only refunds the distribute
     *      portion (burn already happened and is non-reversible).
     * @param boostId The boost to cancel
     */
    function cancelBoost(uint256 boostId) external nonReentrant {
        Boost storage boost = boosts[boostId];
        if (boost.createdAt == 0) revert BoostNotFound();
        if (boost.status != BoostStatus.Active) revert BoostNotActive();
        if (msg.sender != boost.buyer && msg.sender != owner()) revert OnlyBuyerCanCancel();
        if (msg.sender == boost.buyer && block.timestamp < boost.createdAt + CANCEL_DELAY) {
            revert CancelTooEarly();
        }

        // Effects
        boost.status = BoostStatus.Cancelled;
        uint256 refundAmount = boost.distributeAmount;

        // Interactions — refund distribute portion to buyer
        clawd.safeTransfer(boost.buyer, refundAmount);

        emit BoostCancelled(boostId, refundAmount);
    }

    // ─── View Functions ──────────────────────────────────────────────────

    /**
     * @notice Get details of a specific boost
     */
    function getBoost(uint256 boostId) external view returns (Boost memory) {
        if (boosts[boostId].createdAt == 0) revert BoostNotFound();
        return boosts[boostId];
    }

    /**
     * @notice Get all boost IDs
     */
    function getBoostIds() external view returns (uint256[] memory) {
        return boostIds;
    }

    /**
     * @notice Get the total number of boosts
     */
    function getBoostCount() external view returns (uint256) {
        return boostIds.length;
    }

    // ─── Internal Functions ──────────────────────────────────────────────

    function _getBoostAmount(BoostType boostType) internal pure returns (uint256) {
        if (boostType == BoostType.Spark) return SPARK_TOTAL;
        if (boostType == BoostType.Blaze) return BLAZE_TOTAL;
        if (boostType == BoostType.Inferno) return INFERNO_TOTAL;
        revert InvalidBoostType();
    }
}
