import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/prediction_market.dart';
import '../providers/user_provider.dart';
import '../services/bet_service.dart';
import '../services/web3_service.dart';
import '../theme/app_theme.dart';

void showTradePanel(
  BuildContext context,
  PredictionMarket market,
  String selection, {
  double? yesPool,
  double? noPool,
}) {
  final upperSelection = selection.toUpperCase();
  final basePrice = (market.volume.clamp(5, 95) / 100).toDouble();
  final double price = upperSelection == 'YES'
      ? basePrice
      : (1 - basePrice).clamp(0.05, 0.95);
  final Color accentColor =
      upperSelection == 'YES' ? AppTheme.yesCyan : AppTheme.noMagenta;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (modalContext) {
      return _TradePanelSheet(
        market: market,
        selection: upperSelection,
        price: price,
        accentColor: accentColor,
        yesPool: yesPool,
        noPool: noPool,
      );
    },
  );
}

class _TradePanelSheet extends StatefulWidget {
  const _TradePanelSheet({
    required this.market,
    required this.selection,
    required this.price,
    required this.accentColor,
    this.yesPool,
    this.noPool,
  });

  final PredictionMarket market;
  final String selection;
  final double price;
  final Color accentColor;
  final double? yesPool;
  final double? noPool;

  @override
  State<_TradePanelSheet> createState() => _TradePanelSheetState();
}

enum _TradeStatus { idle, checkingBalance, verifyingAllowance, approvingTokens, broadcasting, success, error }

class _TradePanelSheetState extends State<_TradePanelSheet> {
  late double _stake;
  late final TextEditingController _stakeController;
  _TradeStatus _status = _TradeStatus.idle;
  String? _txHash;
  String? _errorMessage;
  String _progressMessage = '';
  double _progress = 0.0;
  late final Web3Service _web3Service;
  final BetService _betService = BetService();

  @override
  void initState() {
    super.initState();
    _stake = 25;
    _stakeController =
        TextEditingController(text: _stake.toStringAsFixed(0));
    _web3Service = context.read<Web3Service>();
  }

  @override
  void dispose() {
    _stakeController.dispose();
    super.dispose();
  }

  void _updateStake(double value) {
    setState(() {
      _stake = value.clamp(1, 100);
      _stakeController.text = _stake.toStringAsFixed(0);
    });
  }

  void _onStakeChanged(String value) {
    final parsed = double.tryParse(value);
    if (parsed == null) return;
    setState(() {
      _stake = parsed.clamp(1, 100);
    });
  }

  _ReturnMeta get _returnMeta {
    final double? yesPool = widget.yesPool;
    final double? noPool = widget.noPool;
    if (yesPool != null && noPool != null) {
      final totalPool = yesPool + noPool;
      final winningPool = widget.selection == 'YES' ? yesPool : noPool;
      if (winningPool > 0 && totalPool > 0) {
        final ratio = totalPool / winningPool;
        final amount = _stake * ratio;
        return _ReturnMeta(
          amount: amount,
          context: 'Live pool · ${ratio.toStringAsFixed(2)}x',
        );
      }
    }

    final impliedMultiplier = widget.price > 0 ? (1 / widget.price) : 1.8;
    final safeMultiplier = impliedMultiplier.isFinite && impliedMultiplier > 0
        ? impliedMultiplier
        : 1.8;
    final amount = _stake * safeMultiplier;
    final label = impliedMultiplier.isFinite
        ? 'Implied odds · ${safeMultiplier.toStringAsFixed(2)}x'
        : 'Mock return · 1.8x';
    return _ReturnMeta(amount: amount, context: label);
  }

  Future<void> _onConfirm() async {
    if (_status != _TradeStatus.idle && _status != _TradeStatus.error) {
      return;
    }

    final userProvider = context.read<UserProvider>();
    if (!userProvider.isLoggedIn || userProvider.user == null) {
      setState(() {
        _status = _TradeStatus.error;
        _errorMessage = 'Please login before placing a prediction.';
      });
      return;
    }

    setState(() {
      _status = _TradeStatus.checkingBalance;
      _txHash = null;
      _errorMessage = null;
      _progressMessage = 'Checking MATIC balance...';
      _progress = 0.1;
    });

    try {
      // Check MATIC balance for gas
      final hasGas = await _web3Service.hasEnoughGas();
      if (!mounted) return;
      
      if (!hasGas) {
        setState(() {
          _status = _TradeStatus.error;
          _errorMessage = 'Insufficient MATIC for gas fees. Please add at least 0.01 POL to your wallet.';
        });
        return;
      }

      print('✅ MATIC balance check passed - proceeding with transaction');

      // Step 1: Verify allowance
      if (!mounted) return;
      setState(() {
        _status = _TradeStatus.verifyingAllowance;
        _progressMessage = 'Verifying Allowance...';
        _progress = 0.25;
      });
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;

      final amountWei = BigInt.from(_stake * 1e18);
      final currentAllowance = await _web3Service.allowance();
      if (!mounted) return;

      // Step 2: Approve tokens if needed
      if (currentAllowance < amountWei) {
        setState(() {
          _status = _TradeStatus.approvingTokens;
          _progressMessage = 'Authorizing UEFA Tokens...';
          _progress = 0.5;
        });
        await _web3Service.approve(amountWei);
        if (!mounted) return;
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;
      }

      // Step 3: Broadcast bet transaction
      setState(() {
        _status = _TradeStatus.broadcasting;
        _progressMessage = 'Broadcasting Bet to Polygon...';
        _progress = 0.75;
      });

      final txHash = await _web3Service.predictOutcome(
        widget.market.marketId,
        widget.selection,
        _stake,
      );
      if (!mounted) return;

      setState(() {
        _txHash = txHash;
        _progressMessage = 'Transaction broadcast! Logging bet...';
        _progress = 0.9;
      });

      // Step 4: Record bet in backend with txHash
      await _betService.recordBet(
        privyDid: userProvider.user!.privyDid,
        matchId: widget.market.marketId,
        prediction: widget.selection == 'YES' ? 'Yes' : 'No',
        amountPol: _stake,
        txHash: txHash,
      );
      if (!mounted) return;

      setState(() {
        _status = _TradeStatus.success;
        _progressMessage = 'Success! Transaction: ${txHash.substring(0, 10)}...';
        _progress = 1.0;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _status = _TradeStatus.error;
        _errorMessage = error.toString();
        _progress = 0.0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final subject = _subjectFromQuestion(widget.market.question);
    final priceLabel = '${(widget.price * 100).toStringAsFixed(0)}¢';

    return Padding(
      padding: EdgeInsets.only(
        bottom: mediaQuery.viewInsets.bottom,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: const Color(0xFF001B59).withOpacity(0.95),
              border: Border(
                top: BorderSide(
                  color: AppTheme.vividCyan.withOpacity(0.6),
                  width: 2,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      child: Container(
                        width: 48,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Predicting ${widget.selection} for $subject',
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.market.question,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: Colors.white70,
                          ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          'Current Price',
                          style:
                              Theme.of(context).textTheme.labelMedium,
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: widget.accentColor),
                          ),
                          child: Text(
                            priceLabel,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Stake — Fan Tokens',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 12),
                    _StakeSlider(
                      value: _stake,
                      accentColor: widget.accentColor,
                      onChanged: _updateStake,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _stakeController,
                            keyboardType:
                                const TextInputType.numberWithOptions(
                              decimal: false,
                            ),
                            onChanged: _onStakeChanged,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.08),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                              prefixText: 'FT ',
                              prefixStyle: const TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          '${_stake.toStringAsFixed(0)} tokens',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _PotentialReturnBox(
                      stake: _stake,
                      potentialReturn: _returnMeta.amount,
                      contextText: _returnMeta.context,
                    ),
                    const SizedBox(height: 24),
                    if (_txHash != null) ...[
                      _ReceiptBadge(txHash: _txHash!),
                      const SizedBox(height: 16),
                    ],
                    if (_status != _TradeStatus.idle && _status != _TradeStatus.success) ...[
                      _TransactionProgress(
                        status: _status,
                        message: _progressMessage,
                        progress: _progress,
                        errorMessage: _errorMessage,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_errorMessage != null && _status == _TradeStatus.error) ...[
                      Text(
                        _errorMessage!,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: Colors.redAccent,
                            ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _ConfirmButton(
                      accentColor: widget.accentColor,
                      status: _status,
                      onPressed: _onConfirm,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _subjectFromQuestion(String question) {
    final trimmed = question.trim().replaceFirst(RegExp(r'\?$'), '');
    final withoutWill =
        trimmed.replaceFirst(RegExp(r'^(Will|Does|Do)\s+', caseSensitive: false), '');
    final tokens = withoutWill.split(' ');
    if (tokens.length >= 2) {
      return '${tokens[0]} ${tokens[1]}';
    }
    return withoutWill.isEmpty ? question : withoutWill;
  }
}

class _StakeSlider extends StatelessWidget {
  const _StakeSlider({
    required this.value,
    required this.accentColor,
    required this.onChanged,
  });

  final double value;
  final Color accentColor;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 8,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
        activeTrackColor: accentColor,
        inactiveTrackColor: Colors.white24,
        thumbColor: Colors.white,
      ),
      child: Slider(
        value: value,
        min: 1,
        max: 100,
        divisions: 99,
        label: '${value.toStringAsFixed(0)} FT',
        onChanged: onChanged,
      ),
    );
  }
}

class _PotentialReturnBox extends StatelessWidget {
  const _PotentialReturnBox({
    required this.stake,
    required this.potentialReturn,
    required this.contextText,
  });

  final double stake;
  final double potentialReturn;
  final String contextText;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.white.withOpacity(0.05),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Potential Return',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 8),
          Text(
            '${potentialReturn.toStringAsFixed(2)} Fan Tokens',
            style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            '${stake.toStringAsFixed(0)} FT · $contextText',
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: Colors.white54),
          ),
        ],
      ),
    );
  }
}

class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton({
    required this.accentColor,
    required this.status,
    required this.onPressed,
  });

  final Color accentColor;
  final _TradeStatus status;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final bool disabled = status != _TradeStatus.idle && status != _TradeStatus.error;

    Widget child;
    switch (status) {
      case _TradeStatus.checkingBalance:
      case _TradeStatus.verifyingAllowance:
      case _TradeStatus.approvingTokens:
      case _TradeStatus.broadcasting:
        child = _LoadingRow(label: 'Processing...');
        break;
      case _TradeStatus.success:
        child = Row(
          key: const ValueKey('success'),
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 12),
            Text('Success'),
          ],
        );
        break;
      case _TradeStatus.error:
        child = const Text(
          'Try Again',
          key: ValueKey('error'),
        );
        break;
      case _TradeStatus.idle:
      default:
        child = const Text(
          'Confirm Prediction',
          key: ValueKey('idle'),
        );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: AppTheme.glow(accentColor),
        borderRadius: BorderRadius.circular(32),
      ),
      child: ElevatedButton(
        style: AppTheme.yesButtonStyle.copyWith(
          backgroundColor: WidgetStateProperty.all(accentColor),
          minimumSize: WidgetStateProperty.all(const Size.fromHeight(64)),
        ),
        onPressed: disabled ? null : onPressed,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: child,
        ),
      ),
    );
  }
}

class _LoadingRow extends StatelessWidget {
  const _LoadingRow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      key: ValueKey(label),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
        const SizedBox(width: 12),
        Text(label),
      ],
    );
  }
}

class _ReceiptBadge extends StatelessWidget {
  const _ReceiptBadge({required this.txHash});

  final String txHash;

  @override
  Widget build(BuildContext context) {
    final shortHash = '${txHash.substring(0, 6)}...${txHash.substring(txHash.length - 4)}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withOpacity(0.06),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          const Icon(Icons.receipt_long, color: Colors.white70),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Receipt',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  shortHash,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: txHash));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Transaction hash copied')),
                );
              }
            },
            icon: const Icon(Icons.copy, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _TransactionProgress extends StatelessWidget {
  const _TransactionProgress({
    required this.status,
    required this.message,
    required this.progress,
    this.errorMessage,
  });

  final _TradeStatus status;
  final String message;
  final double progress;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.white.withOpacity(0.05),
        border: Border.all(
          color: status == _TradeStatus.error
              ? Colors.redAccent.withOpacity(0.5)
              : AppTheme.yesCyan.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (status != _TradeStatus.error)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.yesCyan),
                  ),
                )
              else
                Icon(Icons.error_outline, color: Colors.redAccent, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
          if (status != _TradeStatus.error) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.white.withOpacity(0.1),
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.yesCyan),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${(progress * 100).toInt()}% complete',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReturnMeta {
  const _ReturnMeta({required this.amount, required this.context});

  final double amount;
  final String context;
}
