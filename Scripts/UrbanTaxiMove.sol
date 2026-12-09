// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * UrbanMoveTaxi
 * Automated peer-to-peer taxi booking and fare escrow for UrbanMove Taxi Services (Ireland)
 */
contract UrbanMoveTaxi {
    enum RideStatus { Requested, Accepted, InProgress, Completed, Cancelled }

    struct Driver {
        address payable driverAddress;
        string spsvLicenseHash; // Hashed NTA SPSV license ID for GDPR pseudo-anonymity
        bool isVerified;
    }

    struct Ride {
        uint256 rideId;
        address payable passenger;
        address payable driver;
        bytes32 pickupHash;      // Hashed GPS coordinates (off-chain storage for GDPR)
        bytes32 dropoffHash;
        uint256 fareAmount;
        RideStatus status;
        uint256 timestamp;
    }

    address public regulatorAdmin;
    uint256 public rideCounter;

    mapping(address => Driver) public drivers;
    mapping(uint256 => Ride) public rides;

    // Events for transparent audit trails
    event DriverRegistered(address indexed driver, string spsvLicenseHash);
    event RideRequested(uint256 indexed rideId, address indexed passenger, uint256 fareAmount);
    event RideAccepted(uint256 indexed rideId, address indexed driver);
    event JourneyStarted(uint256 indexed rideId);
    event RideCompleted(uint256 indexed rideId, address indexed driver, uint256 farePaid);
    event RideCancelled(uint256 indexed rideId, address indexed refundedTo, uint256 amount);

    modifier onlyAdmin() {
        require(msg.sender == regulatorAdmin, "Only UrbanMove admin can verify drivers");
        _;
    }

    modifier onlyVerifiedDriver() {
        require(drivers[msg.sender].isVerified, "Driver not NTA-verified");
        _;
    }

    modifier onlyPassenger(uint256 _rideId) {
        require(msg.sender == rides[_rideId].passenger, "Caller is not the passenger");
        _;
    }

    modifier onlyAssignedDriver(uint256 _rideId) {
        require(msg.sender == rides[_rideId].driver, "Caller is not the assigned driver");
        _;
    }

    constructor() {
        regulatorAdmin = msg.sender;
    }

    // 1. Register and verify an Irish SPSV licensed driver
    function registerDriver(address payable _driver, string memory _spsvLicenseHash) external onlyAdmin {
        require(_driver != address(0), "Invalid driver address");
        drivers[_driver] = Driver(_driver, _spsvLicenseHash, true);
        emit DriverRegistered(_driver, _spsvLicenseHash);
    }

    // 2. Passenger books a ride and locks exact fare in smart contract escrow
    function requestRide(bytes32 _pickupHash, bytes32 _dropoffHash) external payable returns (uint256) {
        require(msg.value > 0, "Fare amount must be greater than 0");

        rideCounter++;
        rides[rideCounter] = Ride({
            rideId: rideCounter,
            passenger: payable(msg.sender),
            driver: payable(address(0)),
            pickupHash: _pickupHash,
            dropoffHash: _dropoffHash,
            fareAmount: msg.value,
            status: RideStatus.Requested,
            timestamp: block.timestamp
        });

        emit RideRequested(rideCounter, msg.sender, msg.value);
        return rideCounter;
    }

    // 3. Verified driver accepts the ride
    function acceptRide(uint256 _rideId) external onlyVerifiedDriver {
        Ride storage ride = rides[_rideId];
        require(ride.status == RideStatus.Requested, "Ride not available");
        require(ride.passenger != msg.sender, "Driver cannot accept own ride");

        ride.driver = payable(msg.sender);
        ride.status = RideStatus.Accepted;

        emit RideAccepted(_rideId, msg.sender);
    }

    // 4. Driver confirms passenger pickup
    function startJourney(uint256 _rideId) external onlyAssignedDriver(_rideId) {
        Ride storage ride = rides[_rideId];
        require(ride.status == RideStatus.Accepted, "Ride must be accepted first");

        ride.status = RideStatus.InProgress;
        emit JourneyStarted(_rideId);
    }

    // 5. Passenger confirms destination arrival -> Trustless Escrow Release to Driver
    function completeRide(uint256 _rideId) external onlyPassenger(_rideId) {
        Ride storage ride = rides[_rideId];
        require(ride.status == RideStatus.InProgress, "Journey not in progress");

        ride.status = RideStatus.Completed;
        uint256 payment = ride.fareAmount;
        ride.fareAmount = 0; // Prevent re-entrancy

        (bool success, ) = ride.driver.call{value: payment}("");
        require(success, "Fare transfer failed");

        emit RideCompleted(_rideId, ride.driver, payment);
    }

    // 6. Passenger cancels before journey starts -> Full Escrow Refund
    function cancelRide(uint256 _rideId) external onlyPassenger(_rideId) {
        Ride storage ride = rides[_rideId];
        require(
            ride.status == RideStatus.Requested || ride.status == RideStatus.Accepted,
            "Cannot cancel active or completed ride"
        );

        ride.status = RideStatus.Cancelled;
        uint256 refund = ride.fareAmount;
        ride.fareAmount = 0;

        (bool success, ) = ride.passenger.call{value: refund}("");
        require(success, "Refund transfer failed");

        emit RideCancelled(_rideId, ride.passenger, refund);
    }
}