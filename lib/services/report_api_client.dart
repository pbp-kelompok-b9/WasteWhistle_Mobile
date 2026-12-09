import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/waste_report.dart';

const reportingServer = String.fromEnvironment(
  'REPORTING_SERVER',
  defaultValue: apiBaseUrl,
);

bool _allowsInsecureDevelopmentHost(String host) {
  if (['localhost', '127.0.0.1', '::1', '10.0.2.2'].contains(host)) {
    return true;
  }
  final octets = host.split('.').map(int.tryParse).toList();
  if (octets.length != 4 ||
      octets.any((octet) => octet == null || octet < 0 || octet > 255)) {
    return false;
  }
  final first = octets[0]!;
  final second = octets[1]!;
  return first == 10 ||
      (first == 172 && second >= 16 && second <= 31) ||
      (first == 192 && second == 168);
}

class ReportApiException implements Exception {
  const ReportApiException(this.message, [this.statusCode]);

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ReportApiClient {
  ReportApiClient({http.Client? client, String baseUrl = reportingServer})
    : _client = client ?? http.Client(),
      _baseUri = Uri.parse(baseUrl).resolve('/api/v1/') {
    if (_baseUri.scheme != 'https' &&
        !(_baseUri.scheme == 'http' &&
            _allowsInsecureDevelopmentHost(_baseUri.host))) {
      throw const ReportApiException(
        'Gunakan HTTPS untuk menghubungkan akun ke server.',
      );
    }
  }

  static final shared = ReportApiClient();

  final http.Client _client;
  final Uri _baseUri;
  String? _token;
  bool canModerate = false;

  bool get signedIn => _token != null;

  void useSession({required String token, required bool canModerate}) {
    _token = token;
    this.canModerate = canModerate;
  }

  void signOut() {
    _token = null;
    canModerate = false;
  }

  Map<String, String> _headers({bool includeJson = false}) {
    return {
      'Accept': 'application/json',
      if (_token != null) 'Authorization': 'Token $_token',
      if (includeJson) 'Content-Type': 'application/json',
    };
  }

  void _ensureSuccess(http.Response response, {String? usedToken}) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;

    if (response.statusCode == 401 && usedToken == _token) {
      signOut();
    }

    var message = 'Permintaan gagal (HTTP ${response.statusCode}).';
    if (response.statusCode == 404) {
      message = 'Laporan atau endpoint Reporting tidak ditemukan.';
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map && decoded.isNotEmpty) {
        message = decoded.entries
            .map((entry) {
              final text = entry.value is List
                  ? (entry.value as List).join(' ')
                  : entry.value.toString();
              return ['detail', 'non_field_errors'].contains(entry.key)
                  ? text
                  : '${entry.key}: $text';
            })
            .join('\n');
      }
    } on FormatException {
      // Non-JSON error body from upstream proxy or server.
    }

    throw ReportApiException(message, response.statusCode);
  }

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final usedToken = _token;
    final request = http.Request(method, _baseUri.resolve(path))
      ..followRedirects = false
      ..headers.addAll(_headers(includeJson: body != null));

    if (body != null) {
      request.body = jsonEncode(body);
    }

    late http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const ReportApiException(
        'Server belum menjawab. Coba lagi dengan isian yang sama.',
      );
    } on http.ClientException {
      throw const ReportApiException(
        'Gagal terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }

    _ensureSuccess(response, usedToken: usedToken);
    return response;
  }

  Future<List<WasteReport>> getReports({bool shared = false}) async {
    final response = await _send('GET', shared ? 'reports/map/' : 'reports/');
    final rows = jsonDecode(utf8.decode(response.bodyBytes)) as List;
    return rows
        .map((row) => WasteReport.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<void> createReport(Map<String, dynamic> data) async {
    await _send('POST', 'reports/', body: data);
  }

  Future<void> updateReport(int id, Map<String, dynamic> data) async {
    await _send('PATCH', 'reports/$id/', body: data);
  }

  Future<void> resolveReport(int id) async {
    await _send('POST', 'reports/$id/resolve/', body: {});
  }

  Future<void> deleteReport(int id) async {
    await _send('DELETE', 'reports/$id/');
  }

  Future<Uint8List> getReportPhoto(int id) async {
    final response = await _send('GET', 'reports/$id/photo/');
    return response.bodyBytes;
  }
}
