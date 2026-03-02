import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/prediction_market.dart';
import '../models/team_identity.dart';
import '../theme/app_theme.dart';
import 'glow_button.dart';
import 'trade_panel.dart';

class MarketCard extends StatelessWidget {
  const MarketCard({
    super.key,
    required this.market,
    required this.homeTeam,
    required this.awayTeam,
    this.matchDate,
    this.firstLegScore,
  });

  final PredictionMarket market;
  final TeamIdentity homeTeam;
  final TeamIdentity awayTeam;
  final String? matchDate;
  final String? firstLegScore;

  bool get _isLive => market.status == MarketStatus.open;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final double yesProbability =
        (market.volume / 100).clamp(0, 1).toDouble(); // using volume as %

    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            color: Colors.white.withValues(alpha: 0.08),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: _TeamChip(team: homeTeam)),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.flash_on,
                    color: Colors.white70,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: _TeamChip(team: awayTeam)),
                  if (_isLive) ...[
                    const SizedBox(width: 12),
                    const _LiveBadge(),
                  ],
                ],
              ),
              if (matchDate != null || firstLegScore != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (matchDate != null)
                      Text(
                        matchDate!,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: Colors.white70,
                              letterSpacing: 0.4,
                            ),
                      ),
                    if (matchDate != null && firstLegScore != null)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Icon(
                          Icons.brightness_1,
                          size: 6,
                          color: Colors.white38,
                        ),
                      ),
                    if (firstLegScore != null)
                      Text(
                        '1st Leg: $firstLegScore',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: Colors.white54,
                              letterSpacing: 0.4,
                            ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              Text(
                market.question,
                style: textTheme.displayLarge?.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 20),
              _ProbabilityBar(
                yesProbability: yesProbability,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _ProbabilityLabel(
                    label: 'YES',
                    value: (yesProbability * 100).toStringAsFixed(0),
                    color: AppTheme.yesCyan,
                  ),
                  _ProbabilityLabel(
                    label: 'NO',
                    value: (100 - yesProbability * 100).toStringAsFixed(0),
                    color: AppTheme.noMagenta,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: GlowButton(
                      label: market.outcomeA,
                      style: AppTheme.yesButtonStyle,
                      glowColor: AppTheme.yesCyan,
                      onPressed: () => showTradePanel(
                        context,
                        market,
                        market.outcomeA,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: GlowButton(
                      label: market.outcomeB,
                      style: AppTheme.noButtonStyle,
                      glowColor: AppTheme.noMagenta,
                      onPressed: () => showTradePanel(
                        context,
                        market,
                        market.outcomeB,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamChip extends StatelessWidget {
  const _TeamChip({required this.team});

  final TeamIdentity team;

  @override
  Widget build(BuildContext context) {
    final palette = team.palette.isNotEmpty
        ? team.palette
        : const [Color(0xFF1F3B73), Color(0xFF16243F)];
    final colors = palette.length >= 2
        ? palette
        : [palette.first, palette.first.withValues(alpha: 0.8)];

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: colors.last.withValues(alpha: 0.45),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipOval(
            child: Image.network(
              team.logoUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.sports_soccer,
                color: Colors.white,
                size: 20,
              ),
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            team.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
    );
  }
}

class _LiveBadge extends StatefulWidget {
  const _LiveBadge();

  @override
  State<_LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<_LiveBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.5, end: 1).animate(CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      )),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: Colors.redAccent.withValues(alpha: 0.85),
        ),
        child: Row(
          children: const [
            Icon(Icons.circle, color: Colors.white, size: 8),
            SizedBox(width: 6),
            Text(
              'LIVE',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProbabilityBar extends StatelessWidget {
  const _ProbabilityBar({required this.yesProbability});

  final double yesProbability;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 10,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.white.withValues(alpha: 0.15),
      ),
      child: Stack(
        children: [
          FractionallySizedBox(
            widthFactor: yesProbability,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  colors: [
                    AppTheme.yesCyan,
                    AppTheme.noMagenta.withValues(alpha: 0.85),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProbabilityLabel extends StatelessWidget {
  const _ProbabilityLabel({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                letterSpacing: 1,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          '$value%',
          style: Theme.of(context).textTheme.displayMedium?.copyWith(
                fontSize: 20,
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}
