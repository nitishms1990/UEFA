// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

/// @title UEFA Prediction Market (Polygon optimized)
/// @notice Allows supporters to stake UEFA Fan Tokens on YES/NO outcomes for UEFA markets.
contract UefaPredictionMarket {
    IERC20 public immutable fanToken;
    address public immutable oracle;

    enum Outcome {
        Undefined,
        Yes,
        No
    }

    struct Market {
        bool exists;
        bool resolved;
        Outcome winner;
        uint256 totalYes;
        uint256 totalNo;
    }

    mapping(bytes32 => Market) public markets;
    mapping(bytes32 => mapping(address => uint256)) public yesPositions;
    mapping(bytes32 => mapping(address => uint256)) public noPositions;
    mapping(bytes32 => mapping(address => bool)) public claimed;

    event MarketFunded(bytes32 indexed marketId, address indexed bettor, Outcome outcome, uint256 amount);
    event MarketResolved(bytes32 indexed marketId, Outcome winner);
    event WinningsClaimed(bytes32 indexed marketId, address indexed bettor, uint256 amount);

    modifier onlyOracle() {
        require(msg.sender == oracle, "Not authorized oracle");
        _;
    }

    constructor(IERC20 fanToken_, address oracle_) {
        require(address(fanToken_) != address(0), "Invalid token");
        require(oracle_ != address(0), "Invalid oracle");
        fanToken = fanToken_;
        oracle = oracle_;
    }

    function deposit(bytes32 marketId, Outcome selection, uint256 amount) external {
        require(selection == Outcome.Yes || selection == Outcome.No, "Invalid selection");
        require(amount > 0, "Amount must be > 0");

        Market storage market = markets[marketId];
        if (!market.exists) {
            market.exists = true;
        }
        require(!market.resolved, "Market resolved");

        require(fanToken.transferFrom(msg.sender, address(this), amount), "Transfer failed");

        if (selection == Outcome.Yes) {
            yesPositions[marketId][msg.sender] += amount;
            market.totalYes += amount;
        } else {
            noPositions[marketId][msg.sender] += amount;
            market.totalNo += amount;
        }

        emit MarketFunded(marketId, msg.sender, selection, amount);
    }

    /// @notice Called by backend oracle to resolve a market. winner: 1 for YES, 2 for NO.
    function resolveMarket(bytes32 marketId, uint8 winner) external onlyOracle {
        require(winner == uint8(Outcome.Yes) || winner == uint8(Outcome.No), "Invalid winner");
        Market storage market = markets[marketId];
        require(market.exists, "Unknown market");
        require(!market.resolved, "Already resolved");

        market.resolved = true;
        market.winner = Outcome(winner);

        emit MarketResolved(marketId, market.winner);
    }

    function claim(bytes32 marketId) external {
        Market storage market = markets[marketId];
        require(market.resolved, "Not resolved");
        require(!claimed[marketId][msg.sender], "Already claimed");

        uint256 userStake;
        uint256 winningPool;
        uint256 totalPool = market.totalYes + market.totalNo;

        if (market.winner == Outcome.Yes) {
            userStake = yesPositions[marketId][msg.sender];
            winningPool = market.totalYes;
        } else {
            userStake = noPositions[marketId][msg.sender];
            winningPool = market.totalNo;
        }

        require(userStake > 0, "No winning stake");
        require(winningPool > 0, "No winners");

        claimed[marketId][msg.sender] = true;

        uint256 payout = (userStake * totalPool) / winningPool;
        require(fanToken.transfer(msg.sender, payout), "Payout failed");

        emit WinningsClaimed(marketId, msg.sender, payout);
    }
}
