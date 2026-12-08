import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/education/waste_guide.dart';
import '../models/education/decomposition_info.dart';
import '../models/education/myth_or_fact.dart';
import '../models/education/daily_quiz.dart';

/// Exception thrown when an API request returns a non-2xx status code.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// HTTP client for the WasteWhistle Django REST Framework API.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');
  static const _api = educationApiPrefix;
  Map<String, String> _headers({String? token, bool json = false}) => {
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json; charset=UTF-8',
    if (token != null) 'Authorization': 'Token $token',
  };

  List<dynamic> _results(http.Response response) {
    _ensureSuccess(response);
    final body = jsonDecode(response.body);
    if (body is List) return body;
    if (body is Map<String, dynamic> && body['results'] is List){
        return body['results'] as List;
    }
    throw const FormatException('Unexpected list response from education API.');
  }

  Future<List<WasteGuide>> getWasteGuides() async {
    final response = await _client.get(
      _uri('$_api/waste-guides/'),
      headers: _headers(),
    );
    return _results(response)
        .map((item) => WasteGuide.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<WasteGuide> saveWasteGuide(
    WasteGuide model, {
    required String token,
  }) async => WasteGuide.fromJson(
    await _save('waste-guides/', model.toJson(), token: token, id: model.id),
  );

  Future<List<DecompositionInfo>> getDecompositionInfos() async {
    final response = await _client.get(
      _uri('$_api/decomposition-infos/'),
      headers: _headers(),
    );
    return _results(response)
        .map((item) => DecompositionInfo.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<DecompositionInfo> saveDecompositionInfo(
    DecompositionInfo model, {
    required String token,
  }) async => DecompositionInfo.fromJson(
    await _save(
      'decomposition-infos/',
      model.toJson(),
      token: token,
      id: model.id,
    ),
  );

  Future<List<MythOrFact>> getMythsFacts() async {
    final response = await _client.get(
      _uri('$_api/myths-facts/'),
      headers: _headers(),
    );
    return _results(response)
        .map((item) => MythOrFact.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<MythOrFact> saveMythOrFact(
    MythOrFact model, {
    required String token,
  }) async => MythOrFact.fromJson(
    await _save('myths-facts/', model.toJson(), token: token, id: model.id),
  );

  Future<Map<String, dynamic>> _save(
    String endpoint,
    Map<String, dynamic> body, {
    required String token,
    String? id,
  }) async {
    final path = '$_api/$endpoint${id == null ? '' : '$id/'}';
    final response = id == null
        ? await _client.post(
            _uri(path),
            headers: _headers(token: token, json: true),
            body: jsonEncode(body),
          )
        : await _client.put(
            _uri(path),
            headers: _headers(token: token, json: true),
            body: jsonEncode(body),
          );
    _ensureSuccess(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<void> deleteEducationItem(
    String endpoint,
    String id, {
    required String token,
  }) async {
    final response = await _client.delete(
      _uri('$_api/$endpoint/$id/'),
      headers: _headers(token: token),
    );
    _ensureSuccess(response);
  }

  Future<DailyQuiz> getTodayQuiz({required String token}) async {
    final response = await _client.get(
      _uri('$_api/quiz/today/'),
      headers: _headers(token: token),
    );
    _ensureSuccess(response);
    return DailyQuiz.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<DailyQuiz> startTodayQuiz({required String token}) async {
    final response = await _client.post(
      _uri('$_api/quiz/start/'),
      headers: _headers(token: token),
    );
    _ensureSuccess(response);
    return DailyQuiz.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<Map<String, dynamic>> answerQuizQuestion(
    String questionId,
    String category, {
    required String token,
  }) async {
    final response = await _client.post(
      _uri('$_api/quiz/answer/'),
      headers: _headers(token: token, json: true),
      body: jsonEncode({'question_id': questionId, 'answer': category}),
    );
    _ensureSuccess(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> submitTodayQuiz({required String token}) async {
    final response = await _client.post(
      _uri('$_api/quiz/attempts/'),
      headers: _headers(token: token, json: true),
      body: '{}',
    );
    _ensureSuccess(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<String> obtainToken(String username, String password) async {
    final response = await _client.post(
      _uri('$_api/auth/token/'),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode({'username': username, 'password': password}),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return decoded['token'] as String;
  }

  Future<void> registerAccount({
    required String username,
    required String password1,
    required String password2,
  }) async {
    final response = await _client.post(
      _uri('$_api/auth/register/'),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode({
        'username': username,
        'password1': password1,
        'password2': password2,
      }),
    );
    _ensureSuccess(response);
  }

  Future<bool> getCurrentUserIsStaff({required String token}) async {
    final response = await _client.get(
      _uri('$_api/auth/me/'),
      headers: {'Accept': 'application/json', 'Authorization': 'Token $token'},
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return decoded['is_staff'] == true;
  }

  Future<void> logout({required String token}) async {
    final response = await _client.post(
      _uri('$_api/auth/logout/'),
      headers: {'Accept': 'application/json', 'Authorization': 'Token $token'},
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
