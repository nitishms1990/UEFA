import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:privy_flutter/privy_flutter.dart';
import 'package:web3dart/web3dart.dart';

/// Service responsible for Privy login + Polygon contract interactions.
class Web3Service {
  Web3Service({
    required Privy privy,
    String? rpcUrl,
    String? marketContractAddress,
    String? tokenContractAddress,
    http.Client? httpClient,
    int? chainId,
  })  : _privy = privy,
        _rpcUrl = rpcUrl ?? _envRpcUrl,
        _chainId = chainId ?? _defaultChainId,
        _httpClient = httpClient ?? http.Client(),
        _marketAddress = EthereumAddress.fromHex(
          marketContractAddress ?? _envMarketAddress,
        ),
        _tokenAddress = EthereumAddress.fromHex(
          tokenContractAddress ?? _envTokenAddress,
        ) {
    _client = Web3Client(_rpcUrl, _httpClient, socketConnector: null);
    _marketContract = DeployedContract(
      ContractAbi.fromJson(_marketAbi, 'UefaPredictionMarket'),
      _marketAddress,
    );
    _tokenContract = DeployedContract(
      ContractAbi.fromJson(_erc20Abi, 'UefaToken'),
      _tokenAddress,
    );
    _marketEntryFunction = _resolveMarketEntryFunction();
  }

  static const _defaultRpc =
      'https://polygon-amoy.infura.io/v3/537d59cc6f1f4b8a8e312c62efd6adfd';
  static const _defaultMarketAddress =
      '0x0000000000000000000000000000000000000001';
  static const _defaultTokenAddress =
      '0x0000000000000000000000000000000000000002';
  static const _defaultChainId = 80002;

  static const _envRpcUrl = String.fromEnvironment(
    'RPC_URL',
    defaultValue: _defaultRpc,
  );
  static const _envMarketAddress = String.fromEnvironment(
    'MARKET_CONTRACT_ADDRESS',
    defaultValue: _defaultMarketAddress,
  );
  static const _envTokenAddress = String.fromEnvironment(
    'TOKEN_CONTRACT_ADDRESS',
    defaultValue: _defaultTokenAddress,
  );

  final Privy _privy;
  final String _rpcUrl;
  final http.Client _httpClient;
  final int _chainId;
  late final Web3Client _client;
  late final DeployedContract _marketContract;
  late final DeployedContract _tokenContract;
  late final ContractFunction _marketEntryFunction;
  final EthereumAddress _marketAddress;
  final EthereumAddress _tokenAddress;

  EmbeddedEthereumWallet? _wallet;
  EthereumAddress? _currentWalletAddress;

  Future<EmbeddedEthereumWallet> _ensureWallet() async {
    if (_wallet != null) {
      return _wallet!;
    }

    await _privy.awaitReady();
    final user = _privy.user;
    if (user == null) {
      throw Exception('User not authenticated with Privy');
    }

    if (user.embeddedEthereumWallets.isEmpty) {
      throw Exception('No embedded Ethereum wallet found for user');
    }

    _wallet = user.embeddedEthereumWallets.first;
    _currentWalletAddress = EthereumAddress.fromHex(_wallet!.address);
    return _wallet!;
  }

  Future<EthereumAddress> _getWalletAddress() async {
    await _ensureWallet();
    return _currentWalletAddress!;
  }

  /// Place a YES/NO prediction with allowance + deposit/placeBet handling.
  Future<String> predictOutcome(
    String marketId,
    String outcome,
    double amount,
  ) async {
    final wallet = await _ensureWallet();
    final walletAddress = await _getWalletAddress();
    final isYes = outcome.toLowerCase() == 'yes';
    final selectionValue = isYes ? BigInt.one : BigInt.two;
    final marketKey = _encodeMarketId(marketId);
    final amountWei = _toWei(amount);

    await _ensureAllowance(amountWei);

    // Encode the function call data
    final data = _marketEntryFunction.encodeCall(
      [marketKey, selectionValue, amountWei],
    );

    // Use Privy's wallet provider to send the transaction
    final txParams = {
      'from': walletAddress.hex,
      'to': _marketAddress.hex,
      'data': '0x${data.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}',
      'gas': '0x${450000.toRadixString(16)}',
      'chainId': '0x${_chainId.toRadixString(16)}',
    };

    print('Sending deposit transaction on chain ID: $_chainId (${_chainId.toRadixString(16)})');
    print('Transaction params: $txParams');

    final result = await wallet.provider.request(
      EthereumRpcRequest.ethSendTransaction(jsonEncode(txParams)),
    );

    late final String txHash;
    result.fold(
      onSuccess: (response) => txHash = response.data,
      onFailure: (error) => throw Exception('Transaction failed: ${error.message}'),
    );

    return txHash;
  }

  /// Query the ERC-20 fan token balance for the active wallet.
  Future<double> getFanTokenBalance() async {
    final walletAddress = await _getWalletAddress();

    final balanceFn = _tokenContract.function('balanceOf');
    final result = await _client.call(
      contract: _tokenContract,
      function: balanceFn,
      params: [walletAddress],
    );

    final raw = result.first as BigInt;
    return raw.toDouble() / 1e18;
  }

  Future<BigInt> allowance() async {
    final walletAddress = await _getWalletAddress();
    final allowanceFn = _tokenContract.function('allowance');
    final result = await _client.call(
      contract: _tokenContract,
      function: allowanceFn,
      params: [walletAddress, _marketAddress],
    );
    return result.first as BigInt;
  }

  Future<bool> hasEnoughGas() async {
    final walletAddress = await _getWalletAddress();
    final balance = await _client.getBalance(walletAddress);
    final balanceInMatic = balance.getInWei.toDouble() / 1e18;
    
    print('Chain ID: $_chainId (Polygon Amoy)');
    print('Wallet address: ${walletAddress.hex}');
    print('MATIC balance: $balanceInMatic POL');
    print('Balance in wei: ${balance.getInWei}');
    
    // Require at least 0.01 MATIC for gas (conservative estimate)
    final minGasBalance = BigInt.from(10000000000000000); // 0.01 MATIC in wei
    final hasEnough = balance.getInWei >= minGasBalance;
    
    print('Has enough gas: $hasEnough (required: 0.01 POL, actual: $balanceInMatic POL)');
    
    return hasEnough;
  }

  Future<String> approve(BigInt amountWei) async {
    final wallet = await _ensureWallet();
    final walletAddress = await _getWalletAddress();
    final approvalFn = _tokenContract.function('approve');
    
    // Encode the approve function call
    final data = approvalFn.encodeCall([_marketAddress, amountWei]);

    // Use Privy's wallet provider to send the transaction
    final txParams = {
      'from': walletAddress.hex,
      'to': _tokenAddress.hex,
      'data': '0x${data.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}',
      'gas': '0x${100000.toRadixString(16)}',
      'chainId': '0x${_chainId.toRadixString(16)}',
    };

    print('Sending approval transaction on chain ID: $_chainId (${_chainId.toRadixString(16)})');

    final result = await wallet.provider.request(
      EthereumRpcRequest.ethSendTransaction(jsonEncode(txParams)),
    );

    late final String txHash;
    result.fold(
      onSuccess: (response) => txHash = response.data,
      onFailure: (error) => throw Exception('Approval failed: ${error.message}'),
    );

    return txHash;
  }

  Future<void> _ensureAllowance(BigInt requiredAmount) async {
    final currentAllowance = await allowance();
    if (currentAllowance >= requiredAmount) {
      return;
    }
    await approve(requiredAmount);
  }

  BigInt _toWei(double amount) {
    final scaled = (amount * 1e18).round();
    return BigInt.from(scaled);
  }

  ContractFunction _resolveMarketEntryFunction() {
    try {
      return _marketContract.function('deposit');
    } catch (_) {
      try {
        return _marketContract.function('placeBet');
      } catch (_) {
        throw ArgumentError(
          'Market contract must expose deposit or placeBet entry point.',
        );
      }
    }
  }

  Uint8List _encodeMarketId(String marketId) {
    final bytes = utf8.encode(marketId);
    final buffer = Uint8List(32);
    final length = bytes.length > 32 ? 32 : bytes.length;
    buffer.setRange(0, length, bytes.sublist(0, length));
    return buffer;
  }

  static const _marketAbi = '''[
    {
      "inputs": [
        {"internalType":"bytes32","name":"marketId","type":"bytes32"},
        {"internalType":"uint8","name":"selection","type":"uint8"},
        {"internalType":"uint256","name":"amount","type":"uint256"}
      ],
      "name":"deposit",
      "outputs":[],
      "stateMutability":"nonpayable",
      "type":"function"
    },
    {
      "inputs": [
        {"internalType":"bytes32","name":"marketId","type":"bytes32"},
        {"internalType":"uint8","name":"selection","type":"uint8"},
        {"internalType":"uint256","name":"amount","type":"uint256"}
      ],
      "name":"placeBet",
      "outputs":[],
      "stateMutability":"nonpayable",
      "type":"function"
    }
  ]''';

  static const _erc20Abi = '''[
    {
      "constant":true,
      "inputs":[{"name":"account","type":"address"}],
      "name":"balanceOf",
      "outputs":[{"name":"","type":"uint256"}],
      "stateMutability":"view",
      "type":"function"
    },
    {
      "constant":true,
      "inputs":[
        {"name":"owner","type":"address"},
        {"name":"spender","type":"address"}
      ],
      "name":"allowance",
      "outputs":[{"name":"","type":"uint256"}],
      "stateMutability":"view",
      "type":"function"
    },
    {
      "constant":false,
      "inputs":[
        {"name":"spender","type":"address"},
        {"name":"amount","type":"uint256"}
      ],
      "name":"approve",
      "outputs":[{"name":"","type":"bool"}],
      "stateMutability":"nonpayable",
      "type":"function"
    }
  ]''';
}
