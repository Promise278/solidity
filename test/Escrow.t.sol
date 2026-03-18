// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Escrow} from "../src/Escrow.sol";

/**
 * @title EscrowTest
 * @dev Unit tests for the Escrow contract using Foundry's Forge.
 */
contract EscrowTest is Test {
    Escrow public escrow;
    
    address public buyer = address(0xB0B);
    address public seller = address(0x567);
    address public platform = address(0x111);
    address public other = address(0x999);
    
    uint256 public constant DEPOSIT_AMOUNT = 1 ether;

    function setUp() public {
        // Initial setup: Deploy contract as the buyer
        vm.prank(buyer);
        escrow = new Escrow(seller, platform);
        
        // Fund accounts
        vm.deal(buyer, 10 ether);
        vm.deal(seller, 10 ether);
        vm.deal(platform, 10 ether);
        vm.deal(other, 10 ether);
    }

    // --- Core Functionality Tests ---

    /**
     * @notice Ensures the constructor sets the correct buyer, seller, and platform.
     */
    function test_Initialization() public view {
        (address _buyer, address _seller, , , ) = escrow.swap();
        assertEq(_buyer, buyer, "Incorrect buyer address");
        assertEq(_seller, seller, "Incorrect seller address");
        assertEq(escrow.platform(), platform, "Incorrect platform address");
    }

    /**
     * @notice Tests a successful deposit by the buyer.
     */
    function test_Deposit_Success() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        
        ( , , uint256 amountSaved, bool deposited, ) = escrow.swap();
        assertEq(amountSaved, DEPOSIT_AMOUNT, "Deposit amount mismatch");
        assertTrue(deposited, "Deposit flag should be true");
    }

    /**
     * @notice Tests a successful release of funds to the seller with fee deduction.
     */
    function test_ReleaseFunds_Success() public {
        // Setup: Buyer deposits
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        
        uint256 sellerBalanceBefore = seller.balance;
        uint256 platformBalanceBefore = platform.balance;

        uint256 expectedFee = (DEPOSIT_AMOUNT * escrow.FEE_BPS()) / 10000;
        uint256 expectedSellerAmount = DEPOSIT_AMOUNT - expectedFee;
        
        // Action: Buyer releases funds
        vm.prank(buyer);
        escrow.releaseFunds();
        
        (, , , , bool released) = escrow.swap();
        assertTrue(released, "Released flag should be true");
        assertEq(seller.balance, sellerBalanceBefore + expectedSellerAmount, "Seller did not receive correct amount");
        assertEq(platform.balance, platformBalanceBefore + expectedFee, "Platform did not receive correct fee");
    }

    /**
     * @notice Tests a successful refund to the buyer.
     */
    function test_RefundBuyer_Success() public {
        // Setup: Buyer deposits
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        
        uint256 buyerBalanceBefore = buyer.balance;
        
        // Action: Seller refunds buyer
        vm.prank(seller);
        escrow.refundBuyer();
        
        (, , , , bool released) = escrow.swap();
        assertTrue(released, "Flag should treat refund as a type of release");
        assertEq(buyer.balance, buyerBalanceBefore + DEPOSIT_AMOUNT, "Buyer did not receive refund");
    }

    // --- Security and Guard Tests ---

    /**
     * @notice Unauthorized users should not be able to deposit.
     */
    function test_RevertIf_Deposit_NotBuyer() public {
        vm.prank(other);
        vm.expectRevert("Invalid deposit");
        escrow.deposit{value: DEPOSIT_AMOUNT}();
    }

    /**
     * @notice Deposit should revert if value is 0.
     */
    function test_RevertIf_Deposit_ZeroValue() public {
        vm.prank(buyer);
        vm.expectRevert("Invalid deposit");
        escrow.deposit{value: 0}();
    }

    /**
     * @notice Release should revert if called by someone other than the buyer.
     */
    function test_RevertIf_Release_NotBuyer() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        
        vm.prank(other);
        vm.expectRevert("Invalid release");
        escrow.releaseFunds();
    }

    /**
     * @notice Release should revert if funds were never deposited.
     */
    function test_RevertIf_Release_BeforeDeposit() public {
        vm.prank(buyer);
        vm.expectRevert("Invalid release");
        escrow.releaseFunds();
    }

    /**
     * @notice Refund should revert if called by someone other than the seller.
     */
    function test_RevertIf_Refund_NotSeller() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        
        vm.prank(buyer);
        vm.expectRevert("Invalid refund");
        escrow.refundBuyer();
    }

    /**
     * @notice Funds cannot be released twice.
     */
    function test_RevertIf_ReleasedTwice() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        
        vm.prank(buyer);
        escrow.releaseFunds();
        
        vm.prank(buyer);
        vm.expectRevert("Invalid release");
        escrow.releaseFunds();
    }
}
