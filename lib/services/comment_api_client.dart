// lib/services/comment_api_client.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/comment.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class CommentApiClient {
  CommentApiClient({http.Client? client, this.baseUrl = apiBaseUrl}) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  static const String _basePath = '/comment-api/v1/comments/';

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, String> _headers({String? token, bool jsonBody = false}) {
    return {
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json; charset=UTF-8',
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  Future<List<Comment>> getComments({String? token}) async {
    final response = await _client.get(
      _uri(_basePath),
      headers: _headers(token: token),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body);
    final List<dynamic> rawList = switch (decoded) {
      List list => list,
      Map map when map['comments'] is List => map['comments'] as List,
      Map map when map['results'] is List => map['results'] as List,
      _ => const [],
    };

    return rawList
        .whereType()
        .map((item) => Comment.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<Comment> createComment(
    String content, {
    required String token,
  }) async {
    final response = await _client.post(
      _uri(_basePath),
      headers: _headers(token: token, jsonBody: true),
      body: jsonEncode({'content': content}),
    );
    _ensureSuccess(response);
    return Comment.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<Comment> updateComment(
    int commentId,
    String content, {
    required String token,
  }) async {
    final response = await _client.patch(
      _uri('$_basePath$commentId/'),
      headers: _headers(token: token, jsonBody: true),
      body: jsonEncode({'content': content}),
    );
    _ensureSuccess(response);
    return Comment.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<void> deleteComment(
    int commentId, {
    required String token,
  }) async {
    final response = await _client.delete(
      _uri('$_basePath$commentId/'),
      headers: _headers(token: token),
    );
    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw ApiException(response.statusCode, response.body);
  }
}
