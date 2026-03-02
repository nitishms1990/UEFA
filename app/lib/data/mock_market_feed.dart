import '../models/prediction_market.dart';
import '../models/team_identity.dart';

const _fallbackBadge =
    'https://images.unsplash.com/photo-1522770179533-24471fcdba45?auto=format&fit=crop&w=200&q=60';
const _fallbackHeroImage =
    'https://images.unsplash.com/photo-1461896836934-ffe607ba8211?auto=format&fit=crop&w=1600&q=80';

class MarketFeedItem {
  const MarketFeedItem({
    required this.market,
    required this.home,
    required this.away,
    required this.dateLabel,
    required this.firstLegScore,
    required this.heroImageUrl,
  });

  final PredictionMarket market;
  final TeamIdentity home;
  final TeamIdentity away;
  final String dateLabel;
  final String firstLegScore;
  final String heroImageUrl;

  factory MarketFeedItem.fromMarket(PredictionMarket market) {
    final metadata = market.metadata;

    final homeName = metadata?.homeTeamName ?? metadata?.homeTeamShort ?? 'Home';
    final awayName = metadata?.awayTeamName ?? metadata?.awayTeamShort ?? 'Away';

    final home = TeamIdentity(
      name: homeName,
      logoUrl: metadata?.homeTeamBadgeUrl ?? _fallbackBadge,
    );

    final away = TeamIdentity(
      name: awayName,
      logoUrl: metadata?.awayTeamBadgeUrl ?? _fallbackBadge,
    );

    final dateLabel = _formatDateLabel(
      metadata?.scheduledDate,
      metadata?.scheduledTime,
      metadata?.statusLabel,
    );

    final heroImage = metadata?.matchBannerUrl ??
        metadata?.stadiumThumbUrl ??
        _fallbackHeroImage;

    final status = metadata?.statusLabel ?? 'Not Started';

    return MarketFeedItem(
      market: market,
      home: home,
      away: away,
      dateLabel: dateLabel,
      firstLegScore: status,
      heroImageUrl: heroImage,
    );
  }
}

String _formatDateLabel(String? date, String? time, String? status) {
  if (date == null || date.isEmpty) {
    return status ?? 'Schedule TBA';
  }

  final buffer = StringBuffer(date);
  if (time != null && time.isNotEmpty) {
    buffer.write(' · $time');
  }
  return buffer.toString();
}
