# UrbanMove Taxi

A Solidity smart contract for an automated taxi booking and fare escrow system.

## Features

- Driver registration and verification by an administrator
- Passenger ride requests with ETH fare escrow
- Verified drivers can accept rides
- Journey start and passenger-confirmed completion
- Automatic fare release or cancellation refunds
- On-chain events for an audit trail

## Project Structure

```text
Scripts/UrbanTaxiMove.sol  # Main Solidity smart contract
Scripts/test_contract.py   # Python/Web3 test example
Scripts/run_tests.sh       # Test dependency and launch script
Diagram/                   # Architecture diagram
ScreenShots/               # Deployment and ride lifecycle screenshots
Poster Presentation.pptx   # Project presentation
```

## Prerequisites

- [Ganache](https://trufflesuite.com/ganache/) running on `127.0.0.1:7545`
- Python 3
- Solidity 0.8.20
- `pip` packages: `web3` and `py-solc-x`

## Setup

```bash
cd Scripts
pip install web3 py-solc-x
```

Start Ganache, then deploy `UrbanTaxiMove.sol` using Remix, Ganache, or your preferred Solidity deployment tool.

## Ride Lifecycle

1. The administrator registers and verifies a driver.
2. A passenger requests a ride and sends the fare as ETH.
3. A verified driver accepts the ride.
4. The driver starts the journey.
5. The passenger completes the ride and releases the escrow payment.

A passenger may also cancel a requested or accepted ride to receive a full refund.

## Testing

The scripts in `Scripts/` provide a Python and Ganache testing example:

```bash
cd Scripts
chmod +x run_tests.sh
./run_tests.sh
```

The Python test may need to be updated if its contract function names or deployment file path differ from the current `UrbanTaxiMove.sol` implementation.

## Technologies

- Solidity 0.8.20
- Ethereum / Ganache
- Python
- Web3.py
- py-solc-x
