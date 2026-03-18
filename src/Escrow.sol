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

    constructor(address _seller) {
        swap.buyer = msg.sender;
        swap.seller = _seller;
    }

    function deposit() external payable override {
        require(msg.sender == swap.buyer && !swap.deposited && msg.value > 0, "Invalid deposit");
        swap.amount = msg.value;
        swap.deposited = true;
    }

    function releaseFunds() external override {
        require(msg.sender == swap.buyer && swap.deposited && !swap.released, "Invalid release");
        swap.released = true;
        (bool s, ) = payable(swap.seller).call{value: swap.amount}("");
        require(s, "Fail");
    }

    function refundBuyer() external override {
        require(msg.sender == swap.seller && swap.deposited && !swap.released, "Invalid refund");
        swap.released = true;
        (bool s, ) = payable(swap.buyer).call{value: swap.amount}("");
        require(s, "Fail");
    }
}
