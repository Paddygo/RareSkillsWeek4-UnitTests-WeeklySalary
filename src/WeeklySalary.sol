//Line 6

// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol"; //Why do we import ERC20 instead of IERC20 here? Is it because we only support one token address? If we had multiple we would use IERC20?
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable2Step, Ownable} from "@openzeppelin/contracts/access/Ownable2Step.sol";
import {console} from "forge-std/console.sol";

// specification
// - the contract is used to pay contractors weekly
// - a contractor can withdraw a fixed salary every week
// - if they do not withdraw for more than a week, they also withdraw undrawn salary
// - Example: less than 1 week withdraw: 0 salary
// -          more than 1 week withdraw, but less than 2 weeks: 1 week salary
// -          more than 2 weeks withdraw, but less than 3 weeks: 2 weeks salary
// -          etc.
// - if a contractor is deleted, they cannot withdraw anymore
// - no partial payments, if the contract doesn't have enough balance, the function will revert
// - with InsufficientBalance()

contract WeeklySalary is Ownable2Step {
    using SafeERC20 for ERC20;

    constructor(address tokenAddress) Ownable(msg.sender) {
        token = ERC20(tokenAddress);
    }

    struct Contractor {
        uint256 weeklySalary;
        uint256 lastWithdrawal;
    } // Is the struct name always written in first letter CapsLock.

    mapping(address => Contractor) public contractors;

    ERC20 public immutable token;

    event ContractorCreated(address indexed contractor, uint256 weeklySalary);
    event ContractorDeleted(address indexed contractor);
    event Withdrawal(address indexed contractor, uint256 amount);

    error ContractorAlreadyExists();
    error ContractorDoesNotExist();
    error InvalidContractorAddress();
    error InvalidWeeklySalary();
    error InsufficientBalance();

    function createContractor(address _contractor, uint256 _weeklySalary) external onlyOwner {
        if (_contractor == address(0)) revert InvalidContractorAddress();
        if (_weeklySalary == 0) revert InvalidWeeklySalary();
        if (contractors[_contractor].weeklySalary != 0) {
            revert ContractorAlreadyExists();
        }

        contractors[_contractor] = Contractor({weeklySalary: _weeklySalary, lastWithdrawal: block.timestamp}); // mapping contractors [del nuevo address que ingresamos] = al nuevo struct con los valores{salario que ingresamos en parametros, block.timestamp}

        emit ContractorCreated(_contractor, _weeklySalary);
    }

    function deleteContractor(address _contractor) external onlyOwner {
        if (contractors[_contractor].weeklySalary == 0) {
            revert InvalidContractorAddress();
        }

        delete contractors[_contractor]; //I remember for array there were way more steps to delete a part of the array with and without altering the order. Do you know where I can read

        emit ContractorDeleted(_contractor);
    }

    /*
     * @dev if the balance of the contract is not sufficient, the function will revert
     */
    function withdraw() external {
        Contractor storage contractor = contractors[msg.sender]; //When You Want To MODIFY struct in mapping this line is more efficient StructType storage var = mapping[key];

        if (contractor.weeklySalary == 0) revert ContractorDoesNotExist();

        uint256 timeElapsed = block.timestamp - contractor.lastWithdrawal; // What happens when we have to initialize the first withdrawal? Answer: lastWithdrawal is set as block.timestamp at creation of the struct, therefore it would work.
        uint256 weeksPassed = timeElapsed / 1 weeks;

        if (weeksPassed == 0) return;

        uint256 amount = weeksPassed * contractor.weeklySalary;

        if (token.balanceOf(address(this)) < amount) {
            revert InsufficientBalance();
        }

        contractor.lastWithdrawal += weeksPassed * 1 weeks;

        token.safeTransfer(msg.sender, amount);

        emit Withdrawal(msg.sender, amount);
    }
}
