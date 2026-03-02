import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:privy_flutter/privy_flutter.dart';

import '../models/user_profile.dart';

class DatabaseBusyException implements Exception {
  DatabaseBusyException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({required Privy privy, http.Client? httpClient})
      : _privy = privy,
        _client = httpClient ?? http.Client();

  final Privy _privy;
  final http.Client _client;
  final Uri _baseUri = Uri.parse('http://10.0.2.2:3000/api/auth/login');

  Future<void> sendEmailCode(String email) async {
    try {
      await _privy.awaitReady();
      final result = await _privy.email.sendCode(email);
      result.fold(
        onSuccess: (_) {},
        onFailure: (error) {
          print('Privy sendCode error: ${error.message}');
          throw Exception('Failed to send code: ${error.message}');
        },
      );
    } catch (e) {
      print('sendEmailCode exception: $e');
      rethrow;
    }
  }

  Future<UserProfile> loginWithEmailOtp({
    required String email,
    required String code,
  }) async {
    await _privy.awaitReady();
    final result = await _privy.email.loginWithCode(
      email: email,
      code: code,
    );

    late final PrivyUser user;
    result.fold(
      onSuccess: (value) => user = value,
      onFailure: (error) => throw Exception(error.message),
    );

    final accessToken = await _getAccessToken(user);
    final displayName = _extractDisplayName(user, fallback: email);
    final walletAddress = await _resolveWalletAddress(user);

    return _login(
      user.id,
      walletAddress,
      'embedded',
      idToken: accessToken,
      displayName: displayName,
    );
  }

  Future<UserProfile> _login(
    String did,
    String walletAddress,
    String walletType, {
    String? displayName,
    String? idToken,
  }) async {
    if (idToken == null || idToken.isEmpty) {
      throw Exception('Missing Privy idToken.');
    }
    final response = await _client.post(
      _baseUri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'privy_did': did,
        'wallet_address': walletAddress,
        'wallet_type': walletType,
        if (displayName != null) 'display_name': displayName,
        'id_token': idToken,
      }),
    );

    if (response.statusCode == 423) {
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      throw DatabaseBusyException(
        payload['message'] as String? ?? 'Users DB is locked or unavailable',
      );
    }
    if (response.statusCode != 200) {
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(payload['message'] ?? 'Login failed');
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final user = payload['user'] as Map<String, dynamic>;
    return UserProfile.fromJson(user);
  }

  Future<String> _getAccessToken(PrivyUser user) async {
    final result = await user.getAccessToken();
    late final String token;
    result.fold(
      onSuccess: (value) => token = value,
      onFailure: (error) => throw Exception(error.message),
    );
    return token;
  }

  Future<String> _resolveWalletAddress(PrivyUser user) async {
    if (user.embeddedEthereumWallets.isNotEmpty) {
      return user.embeddedEthereumWallets.first.address;
    }

    final walletResult = await user.createEthereumWallet();
    late final EmbeddedEthereumWallet wallet;
    walletResult.fold(
      onSuccess: (value) => wallet = value,
      onFailure: (error) => throw Exception(error.message),
    );
    return wallet.address;
  }

  String _extractDisplayName(PrivyUser user, {String fallback = 'Privy User'}) {
    final linkedJson = user.linkedAccounts
        .map<Map<String, dynamic>>(
          (account) => account.toJson(),
        )
        .toList(growable: false);
    String? found;

    void inspect(dynamic value) {
      if (found != null) return;
      if (value is Map) {
        for (final entry in value.entries) {
          final key = entry.key.toString().toLowerCase();
          final val = entry.value;
          if (val is String &&
              (key == 'name' || key == 'display_name' || key == 'email')) {
            found = val;
            return;
          }
          inspect(val);
        }
      } else if (value is List) {
        for (final item in value) {
          inspect(item);
        }
      }
    }

    inspect(linkedJson);
    return found ?? fallback;
  }

  Future<void> logout() async {
    try {
      await _privy.awaitReady();
      await _privy.logout();
      print('✅ Successfully logged out from Privy');
    } catch (e) {
      print('⚠️ Logout error: $e');
      rethrow;
    }
  }
}
