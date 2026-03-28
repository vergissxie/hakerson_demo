// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

import 'reactive-lib/src/interfaces/IReactive.sol';
import 'reactive-lib/src/abstract-base/AbstractReactive.sol';

contract FlashShieldReactive is IReactive, AbstractReactive {
    uint256 private immutable priceDroppedTopic0;
    uint256 private immutable chainId;
    uint64 private immutable callbackGasLimit;

    address private oracle;
    address private exchange;

    constructor(
        address _oracle,
        address _exchange,
        uint256 _chainId,
        uint256 _priceDroppedTopic0,
        uint64 _callbackGasLimit
    ) payable {
        oracle = _oracle;
        exchange = _exchange;
        chainId = _chainId;
        priceDroppedTopic0 = _priceDroppedTopic0;
        callbackGasLimit = _callbackGasLimit;

        if (!vm) {
            service.subscribe(
                chainId,
                oracle,
                priceDroppedTopic0,
                REACTIVE_IGNORE,
                REACTIVE_IGNORE,
                REACTIVE_IGNORE
            );
        }
    }

    function react(LogRecord calldata log) external vmOnly {
        if (log._contract == oracle && log.topic_0 == priceDroppedTopic0) {
            
            (, uint256 hedgeAmount) = abi.decode(log.data, (uint256, uint256));
            
            address user = address(uint160(log.topic_1));

            bytes memory payload = abi.encodeWithSignature(
                "openHedge(address,uint256)", 
                user, 
                hedgeAmount
            );

            emit Callback(chainId, exchange, callbackGasLimit, payload);
        }
    }
}