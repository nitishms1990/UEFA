import 'dart:convert';

import 'package:http/http.dart' as http;

class BetService {
  BetService({http.Client? httpClient}) : _client = httpClient ?? http.Client();

  final http.Client _client;
  final Uri _baseUri = Uri.parse('http://10.0.2.2:3000/api/bets');

  Future<void> recordBet({
    required String privyDid,
    required String matchId,
    required String prediction,
    required double amountPol,
    required String txHash,
  }) async {
    final response = await _client.post(
      _baseUri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'privy_did': privyDid,
        'match_id': matchId,
        'prediction': prediction,
        'amount_pol': amountPol,
        'tx_hash': txHash,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to record bet: ${response.statusCode}');
    }
  }
}
