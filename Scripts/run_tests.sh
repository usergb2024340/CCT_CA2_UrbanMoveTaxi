#!/bin/bash
echo "=============================================="
echo " UrbanMove Taxi Services - Smart Contract Test"
echo "=============================================="

echo "[Step 1] Installing Python Web3 & Solidity Compiler dependencies..."
pip install -q web3 py-solc-x

echo "[Step 2] Running automated Ganache deployment and ride lifecycle test..."
python3 test_contract.py

echo "=============================================="
echo " Execution Complete!"
echo "=============================================="
