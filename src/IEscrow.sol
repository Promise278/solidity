// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IEscrow {
    function deposit() external payable;
    function releaseFunds() external;
    function refundBuyer() external;
}