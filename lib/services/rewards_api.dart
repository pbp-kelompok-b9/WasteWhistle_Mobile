import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/reward.dart';
import '../models/reward_summary.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class RewardsApi {
  RewardsApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? apiBaseUrl;

  final http.Client _client;
  final String baseUrl;

  static const String _rewardsPath = '/reward-api/v1/rewards';

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, String> _headers({String? token}) => {
    'Accept': 'application/json',
    if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
  };

  Future<List<Reward>> getRewards({
    String kategori = '',
    int? maksPoin,
    String? token,
  }) async {
    final query = <String, String>{};
    if (kategori.isNotEmpty) {
      query['kategori'] = kategori;
    }
    if (maksPoin != null) {
      query['maks_poin'] = '$maksPoin';
    }

    final path = '$_rewardsPath/';
    final uri = query.isEmpty
        ? _uri(path)
        : _uri(path).replace(queryParameters: query);
    final response = await _client.get(uri, headers: _headers(token: token));
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body);
    final raw = decoded is Map<String, dynamic> && decoded['results'] is List
        ? decoded['results'] as List
        : decoded;
    if (raw is! List) {
      throw const ApiException(200, 'Format katalog hadiah tidak valid.');
    }
    return raw
        .whereType<Map<String, dynamic>>()
        .map(Reward.fromJson)
        .toList(growable: false);
  }

  Future<RewardSummary> getMyRewards({String? token}) async {
    final response = await _client.get(
      _uri('$_rewardsPath/me/'),
      headers: _headers(token: token),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(200, 'Format data poin tidak valid.');
    }
    return RewardSummary.fromJson(decoded);
  }

  Future<String> redeemReward(String id, {String? token}) async {
    final response = await _client.post(
      _uri('$_rewardsPath/$id/redeem/'),
      headers: _headers(token: token),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      final message = decoded['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message;
      }
      final kode = decoded['kode'];
      if (kode is String && kode.trim().isNotEmpty) {
        return 'Berhasil menukar. Kode vouchermu: ${kode.trim()}';
      }
    }
    return 'Hadiah berhasil ditukar.';
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    var message = '';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final candidate = decoded['message'] ?? decoded['detail'];
        if (candidate is String) {
          message = candidate.trim();
        }
      }
    } catch (_) {
      message = '';
    }

    if (message.isEmpty) {
      if (response.statusCode == 401 || response.statusCode == 403) {
        message = 'Silakan login terlebih dahulu untuk menukar hadiah.';
      } else {
        message = 'Permintaan gagal (${response.statusCode}).';
      }
    }
    throw ApiException(response.statusCode, message);
  }
}
