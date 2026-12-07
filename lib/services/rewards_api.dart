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

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<List<Reward>> getRewards({
    String kategori = '',
    int? maksPoin,
  }) async {
    final query = <String, String>{};
    if (kategori.isNotEmpty) {
      query['kategori'] = kategori;
    }
    if (maksPoin != null) {
      query['maks_poin'] = '$maksPoin';
    }

    final path = '/rewards/api/rewards/';
    final uri = query.isEmpty
        ? _uri(path)
        : _uri(path).replace(queryParameters: query);
    final response = await _client.get(
      uri,
      headers: const {'Accept': 'application/json'},
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const ApiException(200, 'Format katalog hadiah tidak valid.');
    }
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(Reward.fromJson)
        .toList(growable: false);
  }

  Future<RewardSummary> getMyRewards() async {
    final response = await _client.get(
      _uri('/rewards/api/saya/'),
      headers: const {'Accept': 'application/json'},
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(200, 'Format data poin tidak valid.');
    }
    return RewardSummary.fromJson(decoded);
  }

  Future<String> redeemReward(String id) async {
    final response = await _client.post(
      _uri('/rewards/api/rewards/$id/tukar/'),
      headers: const {'Accept': 'application/json'},
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic> && decoded['message'] is String) {
      return decoded['message'] as String;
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
