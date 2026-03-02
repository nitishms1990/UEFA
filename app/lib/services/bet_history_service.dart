import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/bet_record.dart';

class BetHistoryService {
  BetHistoryService({http.Client? httpClient})
      : _client = httpClient ?? http.Client();

  final http.Client _client;
  final Uri _baseUri = Uri.parse('http://10.0.2.2:3000/api/bets/user');

  Future<List<BetRecord>> getUserBets(String walletAddress) async {
    if (walletAddress.isEmpty) {
      return [];
    }

    final uri = Uri.parse('$_baseUri/$walletAddress');
    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch user bets: ${response.statusCode}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final betsJson = data['bets'] as List<dynamic>? ?? [];

    return betsJson
        .map((json) => BetRecord.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}
