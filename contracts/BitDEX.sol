// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./IBitcoinKit.sol";

interface IERC20 {
    function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);
    function transfer(address recipient, uint256 amount) external returns (bool);
}

/**
 * @title BitDEX
 * @dev A trustless, non-custodial DEX for exchanging native Bitcoin for EVM assets on Hemi Network.
 * It uses the Hemi Bitcoin Kit (hBK) to verify Bitcoin transactions directly from the EVM.
 */
contract BitDEX {
    IBitcoinKit public immutable hbk;
    IERC20 public immutable usdc;
    uint32 public constant REQUIRED_CONFIRMATIONS = 3;

    struct Intent {
        address maker;
        uint256 usdcAmount;
        uint256 requiredBtc;
        string makerBtcAddress;
        uint256 expirationTime;
        bool isActive;
    }

    mapping(bytes32 => Intent) public intents;
    bytes32[] public intentIds;
    uint256 public intentCounter;

    event IntentCreated(bytes32 indexed intentId, address indexed maker, uint256 usdcAmount, uint256 requiredBtc, string makerBtcAddress, uint256 expirationTime);
    event IntentFulfilled(bytes32 indexed intentId, address indexed taker, bytes32 btcTxId);
    event IntentRefunded(bytes32 indexed intentId, address indexed maker);

    constructor(address _hbk, address _usdc) {
        hbk = IBitcoinKit(_hbk);
        usdc = IERC20(_usdc);
    }

    /**
     * @dev Get a slice of intent IDs.
     */
    function getIntentIds(uint256 _start, uint256 _count) external view returns (bytes32[] memory) {
        uint256 end = _start + _count;
        if (end > intentIds.length) end = intentIds.length;
        if (_start >= end) return new bytes32[](0);

        bytes32[] memory slice = new bytes32[](end - _start);
        for (uint256 i = 0; i < slice.length; i++) {
            slice[i] = intentIds[_start + i];
        }
        return slice;
    }

    /**
     * @dev Maker locks USDC and specifies the required Bitcoin settlement details.
     */
    function createIntent(uint256 _usdcAmount, uint256 _requiredBtc, string calldata _makerBtcAddress, uint256 _duration) external returns (bytes32) {
        require(usdc.transferFrom(msg.sender, address(this), _usdcAmount), "USDC transfer failed");

        bytes32 intentId = keccak256(abi.encodePacked(msg.sender, intentCounter, block.timestamp));
        intentCounter++;
        intentIds.push(intentId);

        uint256 expirationTime = block.timestamp + _duration;

        intents[intentId] = Intent({
            maker: msg.sender,
            usdcAmount: _usdcAmount,
            requiredBtc: _requiredBtc,
            makerBtcAddress: _makerBtcAddress,
            expirationTime: expirationTime,
            isActive: true
        });

        emit IntentCreated(intentId, msg.sender, _usdcAmount, _requiredBtc, _makerBtcAddress, expirationTime);
        return intentId;
    }

    /**
     * @dev Taker fulfills the intent by providing a valid Bitcoin transaction ID.
     * The contract verifies the TxID via hBK, checks confirmations, and validates the output.
     * Front-running is prevented by requiring an OP_RETURN with the Taker's EVM address.
     * @param _intentId The unique ID of the intent.
     * @param _btcTxId The transaction ID on the Bitcoin network.
     */
    function fulfillIntent(bytes32 _intentId, bytes32 _btcTxId) external {
        Intent storage intent = intents[_intentId];
        require(intent.isActive, "Intent not active");
        require(block.timestamp <= intent.expirationTime, "Intent expired");

        // 1. Verify Bitcoin transaction confirms to Hemi's required depth
        uint32 confirmations = hbk.btcTxConfirmations(_btcTxId);
        require(confirmations >= REQUIRED_CONFIRMATIONS, "Not enough BTC confirmations");

        // 2. Fetch transaction details from hVM precompile
        Transaction memory txDetails = hbk.btcTxByTxid(_btcTxId);
        
        bool validOutputFound = false;
        bool frontRunningProtectionMatched = false;

        // 3. Iterate through outputs to validate the payment and Taker identity
        for (uint256 i = 0; i < txDetails.outputs.length; i++) {
            Output memory currentOut = txDetails.outputs[i];
            
            // Validate that the correct amount of BTC was sent to the Maker's address
            if (keccak256(abi.encodePacked(currentOut.outputAddress)) == keccak256(abi.encodePacked(intent.makerBtcAddress)) && currentOut.outValue == intent.requiredBtc) {
                validOutputFound = true;
            }

            // Front-running protection: 
            // Taker must include an OP_RETURN output with their EVM address (20 bytes).
            // This ensures only the person who sent the BTC (or someone they authorize) can claim the USDC.
            if (currentOut.isOpReturn && currentOut.opReturnData.length == 20) {
                address takerEncoded = address(uint160(bytes20(currentOut.opReturnData)));
                if (takerEncoded == msg.sender) {
                    frontRunningProtectionMatched = true;
                }
            }
        }

        require(validOutputFound, "Valid BTC output not found");
        require(frontRunningProtectionMatched, "Front-running protection failed");

        // 4. Settle: Deactivate intent and release USDC to the Taker
        intent.isActive = false;
        require(usdc.transfer(msg.sender, intent.usdcAmount), "USDC release failed");

        emit IntentFulfilled(_intentId, msg.sender, _btcTxId);
    }

    /**
     * @dev Maker reclaims their USDC if the intent has expired without fulfillment.
     * @param _intentId The unique ID of the intent.
     */
    function refundIntent(bytes32 _intentId) external {
        Intent storage intent = intents[_intentId];
        require(intent.isActive, "Intent not active");
        require(block.timestamp > intent.expirationTime, "Intent not yet expired");
        require(msg.sender == intent.maker, "Only maker can refund");

        intent.isActive = false;
        require(usdc.transfer(msg.sender, intent.usdcAmount), "USDC refund failed");

        emit IntentRefunded(_intentId, msg.sender);
    }
}
