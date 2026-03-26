// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IEscrow} from "./IEscrow.sol";

contract Escrow is IEscrow {
    struct Swap {
        address buyer;
        address seller;
        uint256 amount;
        bool deposited;
        bool released;
    }

    Swap public swap;
    address public immutable PLATFORM;
    uint256 public immutable feeBps;

    constructor(address _seller, address _platform, uint256 _feeBps) {
        require(_feeBps <= 10000, "Invalid fee");
        swap.buyer = msg.sender;
        swap.seller = _seller;
        PLATFORM = _platform;
        feeBps = _feeBps;
    }

    modifier onlyBuyer() {
        _checkBuyer();
        _;
    }

    modifier onlySeller() {
        _checkSeller();
        _;
    }

    function _checkBuyer() internal view {
        require(msg.sender == swap.buyer, "Only Buyer");
    }

    function _checkSeller() internal view {
        require(msg.sender == swap.seller, "Only Seller");
    }

    function deposit() external payable override onlyBuyer {
        require(!swap.deposited && msg.value > 0, "Invalid deposit");
        swap.amount = msg.value;
        swap.deposited = true;
    }

    function releaseFunds() external override onlyBuyer {
        require(swap.deposited && !swap.released, "Invalid release");
        swap.released = true;
        uint256 fee = (swap.amount * feeBps) / 10000;
        (bool s1, ) = payable(PLATFORM).call{value: fee}("");
        (bool s2, ) = payable(swap.seller).call{value: swap.amount - fee}("");
        require(s1 && s2, "Fail");
    }

    function refundBuyer() external override onlySeller {
        require(swap.deposited && !swap.released, "Invalid refund");
        swap.released = true;
        (bool s, ) = payable(swap.buyer).call{value: swap.amount}("");
        require(s, "Fail");
    }
}