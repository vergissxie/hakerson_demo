// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

contract FlashShieldOracle {
    event PriceDropped(address indexed user, uint256 currentPrice, uint256 targetHedgeAmount);

    uint256 public immutable liquidationThreshold;
    uint256 public immutable defaultHedgeAmount;

    constructor(uint256 _liquidationThreshold, uint256 _defaultHedgeAmount) {
        liquidationThreshold = _liquidationThreshold;
        defaultHedgeAmount = _defaultHedgeAmount;
    }

    function crashPrice(address user, uint256 newPrice) external {
        if (newPrice < liquidationThreshold) {
            emit PriceDropped(user, newPrice, defaultHedgeAmount);
        }
    }
}