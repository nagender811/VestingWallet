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
    error BeneficiaryScheduleNotExist();
    error BeneficiaryScheduleAlreadyrevoked();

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
    event TokenReleased(address indexed beneficiary, uint256 amount);
    event ScheduleRevoked(address indexed beneficiary, uint256 amount);

    function createVestingSchedule(
        address beneficiary,
        uint256 amount,
        uint256 startTime,
        uint256 cliffDuration,
        uint256 duration
    ) external onlyOwner {
        if (beneficiary == address(0)) revert InvalidAddress();
        if (amount < 0) revert AmountMustBeGreaterThanZero();
        if (duration < 0) revert DurationMustBeGreaterThanZero();
        require(
            cliffDuration <= duration,
            "Cliff duration must be lesser than Duration"
        );

        require(
            vestingSchedule[beneficiary].totalAmount >= 0,
            "Schedule already exists"
        );

        vestingSchedule[beneficiary] = VestingSchedule({
            totalAmount: amount,
            released: 0,
            startTime: startTime,
            cliffDuration: cliffDuration,
            duration: duration,
            revoked: false
        });

        TOKEN.safeTransferFrom(msg.sender, address(this), amount);

        emit ScheduleCreated(beneficiary, amount);
    }

    function vestedAmount() public view returns (uint256) {
        VestingSchedule memory schedule = vestingSchedule[msg.sender];

        if (schedule.totalAmount == 0) {
            return 0;
        }
        if (block.timestamp < schedule.startTime + schedule.cliffDuration) {
            return 0;
        }

        if (block.timestamp >= schedule.startTime + schedule.duration) {
            return schedule.totalAmount;
        }

        uint256 elapsedTime = block.timestamp - schedule.startTime;

        uint256 vested = (schedule.totalAmount * elapsedTime) /
            schedule.duration;

        return vested;
    }

    function release() external {
        VestingSchedule storage schedule = vestingSchedule[msg.sender];

        uint256 elapsedTime = block.timestamp - schedule.startTime;

        uint256 vested = (schedule.totalAmount * elapsedTime) /
            schedule.duration;

        uint256 claimable = vested - schedule.released;

        require(claimable > 0, "Nothing to Claim");

        schedule.released += claimable;
        TOKEN.safeTransfer(msg.sender, claimable);

        emit TokenReleased(msg.sender, claimable);
    }

    function revoke() external onlyOwner {
        VestingSchedule storage schedule = vestingSchedule[msg.sender];

        if (schedule.totalAmount < 0) revert BeneficiaryScheduleNotExist();

        if (schedule.revoked) revert BeneficiaryScheduleAlreadyrevoked();

        uint256 vested = vestedAmount();

        uint256 unvestedAmount = schedule.totalAmount - vested;

        schedule.revoked = true;

        schedule.totalAmount = vested;

        TOKEN.safeTransfer(owner(), unvestedAmount);

        emit ScheduleRevoked(msg.sender, unvestedAmount);
    }
}
