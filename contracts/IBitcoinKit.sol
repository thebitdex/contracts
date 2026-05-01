// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

struct BitcoinHeader {
    uint32 height;
    bytes32 blockHash;
    uint32 version;
    bytes32 previousBlockHash;
    bytes32 merkleRoot;
    uint32 timestamp;
    uint32 bits;
    uint32 nonce;
}

struct SpentDetail {
    bytes32 spendingTxId;
    uint256 inputIndex;
}

struct Input {
    uint256 inValue;
    bytes32 inputTxId;
    uint256 sourceIndex;
    bytes scriptSig;
    uint256 sequence;
    uint256 fullScriptSigLength;
    bool containsFullScriptSig;
}

struct Output {
    uint256 outValue;
    bytes script;
    string outputAddress;
    bool isOpReturn;
    bytes opReturnData;
    bool isSpent;
    uint256 fullScriptLength;
    bool containsFullScript;
    SpentDetail spentDetail;
}

struct Transaction {
    bytes32 containingBlockHash;
    uint256 transactionVersion;
    uint256 size;
    uint256 vSize;
    uint256 lockTime;
    Input[] inputs;
    Output[] outputs;
    uint256 totalInputs;
    uint256 totalOutputs;
    bool containsAllInputs;
    bool containsAllOutputs;
}

struct UTXO {
    bytes32 txId;
    uint256 index;
    uint256 value;
}

interface IBitcoinKit {
    function btcBalAddr(string memory btcAddress) external view returns (uint256);
    function btcHeaderN(uint32 height) external view returns (BitcoinHeader memory);
    function btcLastHeader() external view returns (BitcoinHeader memory);
    function btcTxByTxid(bytes32 txId) external view returns (Transaction memory txs);
    function btcTxConfirmations(bytes32 txId) external view returns (uint32 confirmations);
    function btcUtxosAddrList(string memory btcAddress, uint256 pageNumber, uint256 pageSize) external view returns (UTXO[] memory);
}
