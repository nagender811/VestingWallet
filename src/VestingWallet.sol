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
        TOKEN = IERC20(_tokenAddress);
    }

    event ScheduleCreated(address indexed beneficiary, uint256 amount);

    function createVestingSchedule(
        address beneficiary,
        uint256 amount,
        uint256 _startTime,
        uint256 _cliffDuration,
        uint256 _duration
    ) external onlyOwner {
        if (beneficiary == address(0)) revert InvalidAddress();
        if (amount < 0) revert AmountMustBeGreaterThanZero();
        if (_duration < 0) revert DurationMustBeGreaterThanZero();
        require(
            _cliffDuration <= _duration,
            "Cliff duration must be lesser than Duration"
        );

        require(
            vestingSchedule[beneficiary].totalAmount == 0,
            "Schedule already exists"
        );

        vestingSchedule[beneficiary] = VestingSchedule({
            totalAmount: amount,
            released: 0,
            startTime: _startTime,
            cliffDuration: _cliffDuration,
            duration: _duration,
            revoked: false
        });

        TOKEN.safeTransferFrom(msg.sender, address(this), amount);

        emit ScheduleCreated(beneficiary, amount);
    }

    function vestedAmount() external returns (uint256) {}
}
