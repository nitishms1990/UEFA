import 'dart:convert';
import 'dart:developer';

import 'package:http/http.dart' as http;

import '../models/prediction_market.dart';
class MarketService {
  MarketService({http.Client? httpClient}) : _client = httpClient ?? http.Client();

  final http.Client _client;
  final Uri _baseUri = Uri.parse('http://10.0.2.2:3000/api/markets');

  Future<List<PredictionMarket>> fetchMarkets() async {
    try {
      final response = await _client.get(
        _baseUri,
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        throw Exception('Failed to load markets: ${response.statusCode}');
      }

      final Map<String, dynamic> payload =
          jsonDecode(response.body) as Map<String, dynamic>;
      final List<dynamic> data = payload['markets'] as List<dynamic>? ?? [];
      final markets = data
          .map((json) => PredictionMarket.fromJson(json as Map<String, dynamic>))
          .toList(growable: false);

      log('UEFA Live Feed: ${markets.length} markets loaded');
      return markets;
    } on Exception catch (error, stackTrace) {
      log('Market fetch failed: $error', stackTrace: stackTrace);
      rethrow;
    }
  }
}
