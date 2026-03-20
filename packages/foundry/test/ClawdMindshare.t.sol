// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "../contracts/ClawdMindshare.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @notice Mock ERC20 for testing
contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD", "CLAWD") {
        _mint(msg.sender, 1_000_000 ether);
    }

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

contract ClawdMindshareTest is Test {
    ClawdMindshare public mindshare;
    MockCLAWD public clawd;

    address public owner = address(1);
    address public buyer = address(2);
    address public contributor1 = address(3);
    address public contributor2 = address(4);
    address public contributor3 = address(5);

    function setUp() public {
        clawd = new MockCLAWD();
        mindshare = new ClawdMindshare(address(clawd), owner);

        // Fund buyer with CLAWD
        clawd.transfer(buyer, 100_000 ether);
    }

    // ─── Constructor Tests ───────────────────────────────────────────

    function test_constructor() public view {
        assertEq(address(mindshare.clawd()), address(clawd));
        assertEq(mindshare.owner(), owner);
        assertEq(mindshare.nextBoostId(), 0);
    }

    function test_constructor_revert_zero_clawd() public {
        vm.expectRevert("Zero CLAWD address");
        new ClawdMindshare(address(0), owner);
    }

    // ─── createBoost Tests ──────────────────────────────────────────

    function test_createBoost_spark() public {
        vm.startPrank(buyer);
        clawd.approve(address(mindshare), 1_000 ether);
        mindshare.createBoost(ClawdMindshare.BoostType.Spark);
        vm.stopPrank();

        ClawdMindshare.Boost memory boost = mindshare.getBoost(0);
        assertEq(boost.id, 0);
        assertEq(boost.buyer, buyer);
        assertEq(uint8(boost.boostType), uint8(ClawdMindshare.BoostType.Spark));
        assertEq(uint8(boost.status), uint8(ClawdMindshare.BoostStatus.Active));
        assertEq(boost.totalAmount, 1_000 ether);
        assertEq(boost.distributeAmount, 500 ether);
        assertEq(boost.fulfilledAt, 0);

        // 500 CLAWD burned to dead address
        assertEq(clawd.balanceOf(mindshare.DEAD()), 500 ether);
        // 500 CLAWD held in contract
        assertEq(clawd.balanceOf(address(mindshare)), 500 ether);
        // Stats
        assertEq(mindshare.totalClawdBurned(), 500 ether);
        assertEq(mindshare.totalBoostsCreated(), 1);
    }

    function test_createBoost_blaze() public {
        vm.startPrank(buyer);
        clawd.approve(address(mindshare), 5_000 ether);
        mindshare.createBoost(ClawdMindshare.BoostType.Blaze);
        vm.stopPrank();

        ClawdMindshare.Boost memory boost = mindshare.getBoost(0);
        assertEq(boost.totalAmount, 5_000 ether);
        assertEq(boost.distributeAmount, 2_500 ether);
        assertEq(clawd.balanceOf(mindshare.DEAD()), 2_500 ether);
    }

    function test_createBoost_inferno() public {
        vm.startPrank(buyer);
        clawd.approve(address(mindshare), 20_000 ether);
        mindshare.createBoost(ClawdMindshare.BoostType.Inferno);
        vm.stopPrank();

        ClawdMindshare.Boost memory boost = mindshare.getBoost(0);
        assertEq(boost.totalAmount, 20_000 ether);
        assertEq(boost.distributeAmount, 10_000 ether);
        assertEq(clawd.balanceOf(mindshare.DEAD()), 10_000 ether);
    }

    function test_createBoost_multiple() public {
        vm.startPrank(buyer);
        clawd.approve(address(mindshare), 100_000 ether);
        mindshare.createBoost(ClawdMindshare.BoostType.Spark);
        mindshare.createBoost(ClawdMindshare.BoostType.Blaze);
        mindshare.createBoost(ClawdMindshare.BoostType.Inferno);
        vm.stopPrank();

        assertEq(mindshare.getBoostCount(), 3);
        uint256[] memory ids = mindshare.getBoostIds();
        assertEq(ids.length, 3);
        assertEq(ids[0], 0);
        assertEq(ids[1], 1);
        assertEq(ids[2], 2);
    }

    function test_createBoost_emits_event() public {
        vm.startPrank(buyer);
        clawd.approve(address(mindshare), 1_000 ether);
        vm.expectEmit(true, true, false, true);
        emit ClawdMindshare.BoostCreated(0, buyer, ClawdMindshare.BoostType.Spark, 1_000 ether, block.timestamp);
        mindshare.createBoost(ClawdMindshare.BoostType.Spark);
        vm.stopPrank();
    }

    // ─── fulfillBoost Tests ─────────────────────────────────────────

    function test_fulfillBoost_single_contributor() public {
        // Create boost
        vm.startPrank(buyer);
        clawd.approve(address(mindshare), 1_000 ether);
        mindshare.createBoost(ClawdMindshare.BoostType.Spark);
        vm.stopPrank();

        // Fulfill
        address[] memory contributors = new address[](1);
        uint256[] memory bps = new uint256[](1);
        contributors[0] = contributor1;
        bps[0] = 10_000; // 100%

        vm.prank(owner);
        mindshare.fulfillBoost(0, contributors, bps);

        ClawdMindshare.Boost memory boost = mindshare.getBoost(0);
        assertEq(uint8(boost.status), uint8(ClawdMindshare.BoostStatus.Fulfilled));
        assertTrue(boost.fulfilledAt > 0);
        assertEq(clawd.balanceOf(contributor1), 500 ether);
        assertEq(mindshare.totalClawdDistributed(), 500 ether);
    }

    function test_fulfillBoost_multiple_contributors() public {
        vm.startPrank(buyer);
        clawd.approve(address(mindshare), 5_000 ether);
        mindshare.createBoost(ClawdMindshare.BoostType.Blaze);
        vm.stopPrank();

        address[] memory contributors = new address[](3);
        uint256[] memory bps = new uint256[](3);
        contributors[0] = contributor1;
        contributors[1] = contributor2;
        contributors[2] = contributor3;
        bps[0] = 5_000; // 50%
        bps[1] = 3_000; // 30%
        bps[2] = 2_000; // 20%

        vm.prank(owner);
        mindshare.fulfillBoost(0, contributors, bps);

        assertEq(clawd.balanceOf(contributor1), 1_250 ether);
        assertEq(clawd.balanceOf(contributor2), 750 ether);
        assertEq(clawd.balanceOf(contributor3), 500 ether);
    }

    function test_fulfillBoost_revert_not_owner() public {
        _createSparkBoost();

        address[] memory contributors = new address[](1);
        uint256[] memory bps = new uint256[](1);
        contributors[0] = contributor1;
        bps[0] = 10_000;

        vm.prank(buyer);
        vm.expectRevert();
        mindshare.fulfillBoost(0, contributors, bps);
    }

    function test_fulfillBoost_revert_not_active() public {
        _createSparkBoost();

        address[] memory contributors = new address[](1);
        uint256[] memory bps = new uint256[](1);
        contributors[0] = contributor1;
        bps[0] = 10_000;

        // Fulfill first
        vm.prank(owner);
        mindshare.fulfillBoost(0, contributors, bps);

        // Try again
        vm.prank(owner);
        vm.expectRevert(ClawdMindshare.BoostNotActive.selector);
        mindshare.fulfillBoost(0, contributors, bps);
    }

    function test_fulfillBoost_revert_bps_mismatch() public {
        _createSparkBoost();

        address[] memory contributors = new address[](2);
        uint256[] memory bps = new uint256[](2);
        contributors[0] = contributor1;
        contributors[1] = contributor2;
        bps[0] = 5_000;
        bps[1] = 4_000; // Only 9000, not 10000

        vm.prank(owner);
        vm.expectRevert(ClawdMindshare.BpsExceedsTotal.selector);
        mindshare.fulfillBoost(0, contributors, bps);
    }

    function test_fulfillBoost_revert_empty_contributors() public {
        _createSparkBoost();

        address[] memory contributors = new address[](0);
        uint256[] memory bps = new uint256[](0);

        vm.prank(owner);
        vm.expectRevert(ClawdMindshare.EmptyContributors.selector);
        mindshare.fulfillBoost(0, contributors, bps);
    }

    function test_fulfillBoost_revert_array_mismatch() public {
        _createSparkBoost();

        address[] memory contributors = new address[](2);
        uint256[] memory bps = new uint256[](1);
        contributors[0] = contributor1;
        contributors[1] = contributor2;
        bps[0] = 10_000;

        vm.prank(owner);
        vm.expectRevert(ClawdMindshare.ArrayLengthMismatch.selector);
        mindshare.fulfillBoost(0, contributors, bps);
    }

    function test_fulfillBoost_revert_zero_address() public {
        _createSparkBoost();

        address[] memory contributors = new address[](1);
        uint256[] memory bps = new uint256[](1);
        contributors[0] = address(0);
        bps[0] = 10_000;

        vm.prank(owner);
        vm.expectRevert(ClawdMindshare.ZeroAddress.selector);
        mindshare.fulfillBoost(0, contributors, bps);
    }

    function test_fulfillBoost_revert_not_found() public {
        address[] memory contributors = new address[](1);
        uint256[] memory bps = new uint256[](1);
        contributors[0] = contributor1;
        bps[0] = 10_000;

        vm.prank(owner);
        vm.expectRevert(ClawdMindshare.BoostNotFound.selector);
        mindshare.fulfillBoost(999, contributors, bps);
    }

    // ─── cancelBoost Tests ──────────────────────────────────────────

    function test_cancelBoost_by_buyer_after_7_days() public {
        _createSparkBoost();

        uint256 buyerBalBefore = clawd.balanceOf(buyer);

        // Warp past 7 days
        vm.warp(block.timestamp + 7 days + 1);

        vm.prank(buyer);
        mindshare.cancelBoost(0);

        ClawdMindshare.Boost memory boost = mindshare.getBoost(0);
        assertEq(uint8(boost.status), uint8(ClawdMindshare.BoostStatus.Cancelled));
        // Buyer gets back the distribute portion (500 CLAWD)
        assertEq(clawd.balanceOf(buyer), buyerBalBefore + 500 ether);
    }

    function test_cancelBoost_by_owner_immediately() public {
        _createSparkBoost();

        vm.prank(owner);
        mindshare.cancelBoost(0);

        ClawdMindshare.Boost memory boost = mindshare.getBoost(0);
        assertEq(uint8(boost.status), uint8(ClawdMindshare.BoostStatus.Cancelled));
    }

    function test_cancelBoost_revert_buyer_too_early() public {
        _createSparkBoost();

        vm.prank(buyer);
        vm.expectRevert(ClawdMindshare.CancelTooEarly.selector);
        mindshare.cancelBoost(0);
    }

    function test_cancelBoost_revert_random_user() public {
        _createSparkBoost();

        vm.prank(address(99));
        vm.expectRevert(ClawdMindshare.OnlyBuyerCanCancel.selector);
        mindshare.cancelBoost(0);
    }

    function test_cancelBoost_revert_already_fulfilled() public {
        _createSparkBoost();

        // Fulfill first
        address[] memory contributors = new address[](1);
        uint256[] memory bps = new uint256[](1);
        contributors[0] = contributor1;
        bps[0] = 10_000;

        vm.prank(owner);
        mindshare.fulfillBoost(0, contributors, bps);

        // Try cancel
        vm.warp(block.timestamp + 8 days);
        vm.prank(buyer);
        vm.expectRevert(ClawdMindshare.BoostNotActive.selector);
        mindshare.cancelBoost(0);
    }

    function test_cancelBoost_emits_event() public {
        _createSparkBoost();

        vm.warp(block.timestamp + 8 days);

        vm.prank(buyer);
        vm.expectEmit(true, false, false, true);
        emit ClawdMindshare.BoostCancelled(0, 500 ether);
        mindshare.cancelBoost(0);
    }

    // ─── View Function Tests ────────────────────────────────────────

    function test_getBoost_revert_not_found() public {
        vm.expectRevert(ClawdMindshare.BoostNotFound.selector);
        mindshare.getBoost(0);
    }

    function test_getBoostIds_empty() public view {
        uint256[] memory ids = mindshare.getBoostIds();
        assertEq(ids.length, 0);
    }

    function test_getBoostCount() public {
        assertEq(mindshare.getBoostCount(), 0);
        _createSparkBoost();
        assertEq(mindshare.getBoostCount(), 1);
    }

    // ─── Fuzz Tests ─────────────────────────────────────────────────

    function testFuzz_fulfillBoost_bps_distribution(
        uint256 bps1,
        uint256 bps2
    ) public {
        // Bound bps to valid range
        bps1 = bound(bps1, 1, 9_999);
        bps2 = 10_000 - bps1;

        _createSparkBoost();

        address[] memory contributors = new address[](2);
        uint256[] memory bps = new uint256[](2);
        contributors[0] = contributor1;
        contributors[1] = contributor2;
        bps[0] = bps1;
        bps[1] = bps2;

        vm.prank(owner);
        mindshare.fulfillBoost(0, contributors, bps);

        // Total distributed should equal distribute amount
        uint256 total = clawd.balanceOf(contributor1) + clawd.balanceOf(contributor2);
        assertEq(total, 500 ether);
    }

    // ─── Helpers ────────────────────────────────────────────────────

    function _createSparkBoost() internal {
        vm.startPrank(buyer);
        clawd.approve(address(mindshare), 1_000 ether);
        mindshare.createBoost(ClawdMindshare.BoostType.Spark);
        vm.stopPrank();
    }
}
