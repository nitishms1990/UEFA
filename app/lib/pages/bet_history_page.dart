import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/bet_record.dart';
import '../providers/user_provider.dart';
import '../services/bet_history_service.dart';
import '../theme/app_theme.dart';

class BetHistoryPage extends StatelessWidget {
  const BetHistoryPage({super.key});

  static final BetHistoryService _betHistoryService = BetHistoryService();

  Future<List<BetRecord>> _loadBets(String walletAddress) async {
    try {
      return await _betHistoryService.getUserBets(walletAddress);
    } catch (error) {
      debugPrint('Failed to load bets: $error');
      rethrow;
    }
  }

  Future<void> _openPolygonscan(BuildContext context, String txHash) async {
    if (txHash.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction hash not available')),
      );
      return;
    }

    final url = Uri.parse('https://amoy.polygonscan.com/tx/$txHash');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Polygonscan')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF001B59),
      appBar: AppBar(
        backgroundColor: const Color(0xFF001B59),
        elevation: 0,
        title: const Text(
          'My Bets',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Consumer<UserProvider>(
        builder: (context, userProvider, child) {
          if (!userProvider.isLoggedIn || userProvider.user == null) {
            return _buildLoginPrompt();
          }

          return FutureBuilder<List<BetRecord>>(
            future: _loadBets(userProvider.user!.walletAddress),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.yesCyan),
                  ),
                );
              }

              if (snapshot.hasError) {
                return _buildErrorState(snapshot.error.toString());
              }

              final bets = snapshot.data ?? [];
              if (bets.isEmpty) {
                return _buildEmptyState();
              }

              return _buildBetsList(bets);
            },
          );
        },
      ),
    );
  }

  Widget _buildLoginPrompt() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.lock_outline,
            size: 64,
            color: Colors.white.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'Please login to view your bets',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Colors.redAccent.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'Failed to load bets',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withOpacity(0.4),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: 64,
            color: Colors.white.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No bets yet',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Place your first prediction to get started!',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBetsList(List<BetRecord> bets) {
    return Builder(
      builder: (context) => ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: bets.length,
        itemBuilder: (context, index) {
          final bet = bets[index];
          return _BetListItem(
            bet: bet,
            onViewExplorer: () => _openPolygonscan(context, bet.txHash),
          );
        },
      ),
    );
  }
}

class _BetListItem extends StatelessWidget {
  const _BetListItem({
    required this.bet,
    required this.onViewExplorer,
  });

  final BetRecord bet;
  final VoidCallback onViewExplorer;

  Color get _selectionColor {
    return bet.prediction.toLowerCase() == 'yes'
        ? AppTheme.yesCyan
        : AppTheme.noMagenta;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: const Color(0xFF001B59).withOpacity(0.6),
        border: Border.all(
          color: _selectionColor.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _formatMatchName(bet.matchId),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _selectionColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _selectionColor.withOpacity(0.5),
                  ),
                ),
                child: Text(
                  bet.prediction.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _selectionColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.account_balance_wallet,
                size: 16,
                color: Colors.white.withOpacity(0.6),
              ),
              const SizedBox(width: 6),
              Text(
                '${bet.amountPol.toStringAsFixed(2)} UEF',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _getStatusColor(bet.status).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  bet.status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _getStatusColor(bet.status),
                  ),
                ),
              ),
            ],
          ),
          if (bet.txHash.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(color: Colors.white12, height: 1),
            const SizedBox(height: 12),
            InkWell(
              onTap: onViewExplorer,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.open_in_new,
                      size: 16,
                      color: AppTheme.vividCyan,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'View on Polygonscan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.vividCyan,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 12,
                      color: AppTheme.vividCyan.withOpacity(0.6),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatMatchName(String matchId) {
    // Try to extract a readable match name from the matchId
    // Format is typically like "match_123_team1_vs_team2"
    final parts = matchId.split('_');
    if (parts.length >= 4) {
      final team1 = parts[2].replaceAll('-', ' ');
      final team2 = parts.last.replaceAll('-', ' ');
      return '${_capitalize(team1)} vs ${_capitalize(team2)}';
    }
    return matchId;
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orangeAccent;
      case 'confirmed':
        return Colors.greenAccent;
      case 'failed':
        return Colors.redAccent;
      default:
        return Colors.white54;
    }
  }
}
