// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IERC20} from "@openzeppelin/contracts/interfaces/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

contract VestingWallet is Ownable {
    using SafeERC20 for IERC20;

    error InvalidAddress();
    error AmountMustBeGreaterThanZero();
    error DurationMustBeGreaterThanZero();

    IERC20 public immutable TOKEN;

    struct VestingSchedule {
        uint256 totalAmount;
        uint256 released;
        uint256 startTime;
        uint256 cliffDuration;
        uint256 duration;
        bool revoked;
    }

    mapping(address => VestingSchedule) public vestingSchedule;

    constructor(address _tokenAddress) Ownable(msg.sender) {
        if (_tokenAddress == address(0)) revert InvalidAddress();
        Ownable(msg.sender);
        TOKEN = IERC20(_tokenAddress );
    }

    event ScheduleCreated(address indexed beneficiary, uint256 amount);

    
}
