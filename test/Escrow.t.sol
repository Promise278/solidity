// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Escrow} from "../src/Escrow.sol";

contract EscrowTest is Test {
    Escrow escrow;
    address buyer = address(1);
    address seller = address(2);
    address platform = address(3);

    function setUp() public {
        vm.prank(buyer);
        escrow = new Escrow(seller, platform, 100); // 1%
        vm.deal(buyer, 10 ether);
    }

    function test_deposit() public {
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();
        (,, uint256 amt, bool dep, ) = escrow.swap();
        assertEq(amt, 1 ether);
        assertTrue(dep);
    }

    function test_release() public {
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();
        
        vm.prank(buyer);
        escrow.releaseFunds();
        
        assertEq(seller.balance, 0.99 ether);
        assertEq(platform.balance, 0.01 ether);
    }

    function test_release_custom_fee() public {
        vm.prank(buyer);
        Escrow customEscrow = new Escrow(seller, platform, 500); // 5%
        vm.deal(buyer, 1 ether);
        
        vm.prank(buyer);
        customEscrow.deposit{value: 1 ether}();
        
        vm.prank(buyer);
        customEscrow.releaseFunds();
        
        assertEq(platform.balance, 0.05 ether);
        assertEq(seller.balance, 0.95 ether);
    }

    function test_refund() public {
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();
        
        vm.prank(seller);
        escrow.refundBuyer();
        
        assertEq(buyer.balance, 10 ether);
    }

    function test_fail_unauthorized() public {
        vm.deal(address(4), 1 ether);
        vm.prank(address(4));
        vm.expectRevert("Only Buyer");
        escrow.deposit{value: 1 ether}();
    }
}
