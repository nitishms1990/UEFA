class BetRecord {
  const BetRecord({
    required this.betId,
    required this.privyDid,
    required this.matchId,
    required this.prediction,
    required this.amountPol,
    required this.txHash,
    required this.status,
  });

  final String betId;
  final String privyDid;
  final String matchId;
  final String prediction;
  final double amountPol;
  final String txHash;
  final String status;

  factory BetRecord.fromJson(Map<String, dynamic> json) {
    return BetRecord(
      betId: json['bet_id'] as String? ?? '',
      privyDid: json['privy_did'] as String? ?? '',
      matchId: json['match_id'] as String? ?? '',
      prediction: json['prediction'] as String? ?? 'Yes',
      amountPol: (json['amount_pol'] as num?)?.toDouble() ?? 0.0,
      txHash: json['tx_hash'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bet_id': betId,
      'privy_did': privyDid,
      'match_id': matchId,
      'prediction': prediction,
      'amount_pol': amountPol,
      'tx_hash': txHash,
      'status': status,
    };
  }
}
