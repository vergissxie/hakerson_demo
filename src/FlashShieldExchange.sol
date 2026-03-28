// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

import 'reactive-lib/src/abstract-base/AbstractCallback.sol';

contract FlashShieldExchange is AbstractCallback {
    mapping(address => uint256) public userHedgePositions;
    
    event HedgeOpened(address indexed user, uint256 hedgeAmount, string message);

    constructor(address _callback_sender) AbstractCallback(_callback_sender) payable {}


    function openHedge(address user, uint256 amount) external {
        userHedgePositions[user] += amount;
        emit HedgeOpened(user, amount, "FlashShield: Short position automatically opened!");
    }

    function getPosition(address user) external view returns (uint256) {
        return userHedgePositions[user];
    }
}