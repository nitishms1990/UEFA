enum MarketStatus { open, closed, resolved }

double _parseVolume(num value) => value.toDouble();

class PredictionMarketMetadata {
  final String? homeTeamId;
  final String? homeTeamName;
  final String? homeTeamShort;
  final String? homeTeamBadgeUrl;
  final String? awayTeamId;
  final String? awayTeamName;
  final String? awayTeamShort;
  final String? awayTeamBadgeUrl;
  final String? stadiumThumbUrl;
  final String? matchBannerUrl;
  final String? leagueBadgeUrl;
  final String? scheduledDate;
  final String? scheduledTime;
  final String? statusLabel;

  const PredictionMarketMetadata({
    this.homeTeamId,
    this.homeTeamName,
    this.homeTeamShort,
    this.homeTeamBadgeUrl,
    this.awayTeamId,
    this.awayTeamName,
    this.awayTeamShort,
    this.awayTeamBadgeUrl,
    this.stadiumThumbUrl,
    this.matchBannerUrl,
    this.leagueBadgeUrl,
    this.scheduledDate,
    this.scheduledTime,
    this.statusLabel,
  });

  factory PredictionMarketMetadata.fromJson(Map<String, dynamic> json) {
    return PredictionMarketMetadata(
      homeTeamId: json['homeTeamId'] as String?,
      homeTeamName: json['homeTeamName'] as String?,
      homeTeamShort: json['homeTeamShort'] as String?,
      homeTeamBadgeUrl: json['homeTeamBadgeUrl'] as String?,
      awayTeamId: json['awayTeamId'] as String?,
      awayTeamName: json['awayTeamName'] as String?,
      awayTeamShort: json['awayTeamShort'] as String?,
      awayTeamBadgeUrl: json['awayTeamBadgeUrl'] as String?,
      stadiumThumbUrl: json['stadiumThumbUrl'] as String?,
      matchBannerUrl: json['matchBannerUrl'] as String?,
      leagueBadgeUrl: json['leagueBadgeUrl'] as String?,
      scheduledDate: json['scheduledDate'] as String?,
      scheduledTime: json['scheduledTime'] as String?,
      statusLabel: json['statusLabel'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'homeTeamId': homeTeamId,
        'homeTeamName': homeTeamName,
        'homeTeamShort': homeTeamShort,
        'homeTeamBadgeUrl': homeTeamBadgeUrl,
        'awayTeamId': awayTeamId,
        'awayTeamName': awayTeamName,
        'awayTeamShort': awayTeamShort,
        'awayTeamBadgeUrl': awayTeamBadgeUrl,
        'stadiumThumbUrl': stadiumThumbUrl,
        'matchBannerUrl': matchBannerUrl,
        'leagueBadgeUrl': leagueBadgeUrl,
        'scheduledDate': scheduledDate,
        'scheduledTime': scheduledTime,
        'statusLabel': statusLabel,
      };
}

class PredictionMarket {
  final String marketId;
  final String question;
  final String outcomeA; // typically "Yes"
  final String outcomeB; // typically "No"
  final double volume;
  final MarketStatus status;
  final PredictionMarketMetadata? metadata;

  const PredictionMarket({
    required this.marketId,
    required this.question,
    required this.outcomeA,
    required this.outcomeB,
    required this.volume,
    required this.status,
    this.metadata,
  });

  factory PredictionMarket.fromJson(Map<String, dynamic> json) {
    return PredictionMarket(
      marketId: json['marketId'] as String,
      question: json['question'] as String,
      outcomeA: json['outcomeA'] as String,
      outcomeB: json['outcomeB'] as String,
      volume: _parseVolume(json['volume'] as num),
      status: MarketStatus.values.firstWhere(
        (status) => status.name.toLowerCase() ==
            (json['status'] as String).toLowerCase(),
        orElse: () => MarketStatus.open,
      ),
      metadata: json['metadata'] == null
          ? null
          : PredictionMarketMetadata.fromJson(
              json['metadata'] as Map<String, dynamic>,
            ),
    );
  }

  Map<String, dynamic> toJson() => {
        'marketId': marketId,
        'question': question,
        'outcomeA': outcomeA,
        'outcomeB': outcomeB,
        'volume': volume,
        'status': status.name,
        if (metadata != null) 'metadata': metadata!.toJson(),
      };
}
