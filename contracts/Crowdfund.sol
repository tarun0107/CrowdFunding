// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

contract Crowdfund {
    address public immutable owner;
    uint256 public immutable goal;       // in wei
    uint64  public immutable deadline;   // timestamp (seconds)
    uint256 public totalRaised;
    bool    public goalWithdrawn;

    mapping(address => uint256) public contributions;

    event Contributed(address indexed contributor, uint256 amount, uint256 newTotal);
    event WithdrawnByOwner(uint256 amount);
    event Refunded(address indexed contributor, uint256 amount);

    error AfterDeadline();
    error BeforeDeadline();
    error GoalNotReached();
    error GoalAlreadyWithdrawn();
    error NothingToRefund();
    error OnlyOwner();

    constructor(uint256 _goal, uint64 _durationSeconds) {
        require(_goal > 0, "goal=0");
        require(_durationSeconds > 0, "duration=0");
        owner = msg.sender;
        goal = _goal;
        deadline = uint64(block.timestamp) + _durationSeconds;
    }

    // --- Views ---
    function timeLeft() external view returns (uint64) {
        if (block.timestamp >= deadline) return 0;
        return uint64(deadline - block.timestamp);
    }

    // --- Core ---
    function contribute() external payable {
        if (block.timestamp >= deadline) revert AfterDeadline();
        require(msg.value > 0, "value=0");
        contributions[msg.sender] += msg.value;
        totalRaised += msg.value;
        emit Contributed(msg.sender, msg.value, totalRaised);
    }

    /// @notice Owner withdraws full balance if goal met after deadline.
    function withdrawOwner() external {
        if (msg.sender != owner) revert OnlyOwner();
        if (block.timestamp < deadline) revert BeforeDeadline();
        if (totalRaised < goal) revert GoalNotReached();
        if (goalWithdrawn) revert GoalAlreadyWithdrawn();

        goalWithdrawn = true; // effects first
        uint256 amount = address(this).balance;
        (bool ok, ) = payable(owner).call{value: amount}("");
        require(ok, "transfer failed");
        emit WithdrawnByOwner(amount);
    }

    /// @notice Contributors reclaim funds if goal not met after deadline.
    function claimRefund() external {
        if (block.timestamp < deadline) revert BeforeDeadline();
        if (totalRaised >= goal) revert GoalNotReached();

        uint256 bal = contributions[msg.sender];
        if (bal == 0) revert NothingToRefund();

        contributions[msg.sender] = 0; // effects first
        (bool ok, ) = payable(msg.sender).call{value: bal}("");
        require(ok, "refund failed");
        emit Refunded(msg.sender, bal);
    }

    // Prevent accidental ETH outside contribute()
    receive() external payable {
        revert("use contribute()");
    }
}