import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:wastewhistle_mobile/config.dart';
import 'package:wastewhistle_mobile/models/waste_bank.dart';

/// Exception thrown when an API request returns a non-2xx status code.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// HTTP client for the WasteWhistle Django REST Framework backend.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<List<WasteBank>> getWasteBanks() async {
    final response = await _client.get(
      _uri('/directory-api/v1/wastebanks/'),
      headers: const {'Accept': 'application/json'},
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((item) => WasteBank.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<WasteBank> createWastebank(
    WasteBank wastebank, {
    required String token,
  }) async {
    final response = await _client.post(
      _uri('/directory-api/v1/wastebanks/'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Token $token',
      },
      body: jsonEncode(wastebank.toJson()),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return WasteBank.fromJson(decoded);
  }

  Future<WasteBank> updateWasteBank(
    String wasteBankId,
    WasteBank wastebank, {
    required String token,
  }) async {
    final response = await _client.patch(
      _uri('/directory-api/v1/wastebanks/$wasteBankId/'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Token $token',
      },
      body: jsonEncode(wastebank.toJson()),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return WasteBank.fromJson(decoded);
  }

  Future<void> deleteWasteBank(
    String wasteBankId, {
    required String token,
  }) async {
    final response = await _client.delete(
      _uri('/directory-api/v1/wastebanks/$wasteBankId/'),
      headers: {'Accept': 'application/json', 'Authorization': 'Token $token'},
    );
    _ensureSuccess(response);
  }

  Future<String> obtainToken(String username, String password) async {
    final response = await _client.post(
      _uri('/api/v1/auth/token/'),
      body: {'username': username, 'password': password},
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return decoded['token'] as String;
  }

  Future<void> logout({required String token}) async {
    final response = await _client.post(
      _uri('/api/v1/auth/logout/'),
      headers: {'Authentication': 'Token $token'},
    );
    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw ApiException(response.statusCode, response.body);
  }
}
