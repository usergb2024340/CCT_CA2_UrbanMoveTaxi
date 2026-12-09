from web3 import Web3
from solcx import compile_source, install_solc

# 1. Connect to local Ganache blockchain
w3 = Web3(Web3.HTTPProvider("http://127.0.0.1:7545"))
assert w3.is_connected(), "Error: Could not connect to Ganache on port 7545"
print("Connected to Ganache:", w3.is_connected())

passenger = w3.eth.accounts[0]
driver = w3.eth.accounts[1]
print(f"Initial Passenger Balance: {w3.from_wei(w3.eth.get_balance(passenger), 'ether')} ETH")
print(f"Initial Driver Balance:    {w3.from_wei(w3.eth.get_balance(driver), 'ether')} ETH\n")

# 2. Compile UrbanMoveTaxi.sol
install_solc("0.8.20")
with open("UrbanMoveTaxi.sol", "r") as f:
    contract_source = f.read()

compiled = compile_source(contract_source, output_values=["abi", "bin"], solc_version="0.8.20", evm_version="paris")
_, contract_interface = compiled.popitem()

# 3. Deploy Contract & Lock 2 ETH Fare in Escrow (Passenger)
UrbanMove = w3.eth.contract(abi=contract_interface["abi"], bytecode=contract_interface["bin"])
tx_hash = UrbanMove.constructor().transact({"from": passenger, "value": w3.to_wei(2, "ether")})
receipt = w3.eth.wait_for_transaction_receipt(tx_hash)
taxi = w3.eth.contract(address=receipt.contractAddress, abi=contract_interface["abi"])
print(f"[1] Ride Requested & Contract Deployed at: {receipt.contractAddress}")
print(f"    Current Ride State: {taxi.functions.state().call()} (0 = Created)")

# 4. Driver Accepts Ride
tx_accept = taxi.functions.acceptRide().transact({"from": driver})
w3.eth.wait_for_transaction_receipt(tx_accept)
print(f"[2] Ride Accepted by Driver: {driver}")
print(f"    Current Ride State: {taxi.functions.state().call()} (1 = Accepted)")

# 5. Driver Starts Journey
tx_start = taxi.functions.startRide().transact({"from": driver})
w3.eth.wait_for_transaction_receipt(tx_start)
print(f"[3] Journey Started")
print(f"    Current Ride State: {taxi.functions.state().call()} (2 = InProgress)")

# 6. Passenger Completes Ride -> Escrow Releases 2 ETH to Driver
tx_complete = taxi.functions.completeRide().transact({"from": passenger})
w3.eth.wait_for_transaction_receipt(tx_complete)
print(f"[4] Ride Completed & Escrowed Fare Released")
print(f"    Current Ride State: {taxi.functions.state().call()} (3 = Completed)\n")

print(f"Final Passenger Balance:   {w3.from_wei(w3.eth.get_balance(passenger), 'ether')} ETH")
print(f"Final Driver Balance:      {w3.from_wei(w3.eth.get_balance(driver), 'ether')} ETH")
