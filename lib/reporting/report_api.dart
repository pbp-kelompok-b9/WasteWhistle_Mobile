import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config.dart';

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

class ReportError implements Exception {
  const ReportError(this.message, [this.status]);
  final String message;
  final int? status;
  @override
  String toString() => message;
}

class WasteReport {
  WasteReport.fromJson(Map<String, dynamic> data)
    : id = data['id'] as int,
      title = data['title'] as String,
      description = data['description'] as String,
      note = data['location_note'] as String? ?? '',
      latitude = double.parse(data['latitude'].toString()),
      longitude = double.parse(data['longitude'].toString()),
      created = DateTime.parse(data['created_at'] as String),
      resolved = data['is_resolved'] == true,
      mine = data['is_mine'] == true,
      hasPhoto = data['has_photo'] == true;

  final int id;
  final String title, description, note;
  final double latitude, longitude;
  final DateTime created;
  final bool resolved, mine, hasPhoto;

  String get dateLabel {
    final date = created.toUtc().add(const Duration(hours: 7));
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year} · ${two(date.hour)}:${two(date.minute)} WIB';
  }
}

String newSubmissionId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = 64 | (bytes[6] & 15);
  bytes[8] = 128 | (bytes[8] & 63);
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class ReportApi {
  ReportApi({http.Client? client, String server = reportingServer})
    : _client = client ?? http.Client(),
      _base = Uri.parse(server).resolve('/api/v1/') {
    if (_base.scheme != 'https' &&
        !(_base.scheme == 'http' &&
            _allowsInsecureDevelopmentHost(_base.host))) {
      throw const ReportError(
        'Gunakan HTTPS untuk menghubungkan akun ke server.',
      );
    }
  }

  static final shared = ReportApi();
  final http.Client _client;
  final Uri _base;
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

  Future<http.Response> _request(
    String method,
    String path, [
    Map<String, dynamic>? data,
  ]) async {
    final request = http.Request(method, _base.resolve(path))
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    final token = _token;
    if (token != null) request.headers['Authorization'] = 'Token $token';
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    late http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const ReportError(
        'Server belum menjawab. Coba lagi dengan isian yang sama.',
      );
    } on http.ClientException {
      throw const ReportError(
        'Gagal terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }
    if (response.statusCode == 401 && token == _token) signOut();
    var message = 'Permintaan gagal (HTTP ${response.statusCode}).';
    if (response.statusCode == 404) {
      message = 'Laporan atau endpoint Reporting tidak ditemukan.';
    }
    try {
      final error = jsonDecode(utf8.decode(response.bodyBytes));
      if (error is Map && error.isNotEmpty) {
        message = error.entries
            .map((e) {
              final text = e.value is List
                  ? (e.value as List).join(' ')
                  : e.value.toString();
              return ['detail', 'non_field_errors'].contains(e.key)
                  ? text
                  : '${e.key}: $text';
            })
            .join('\n');
      }
    } on FormatException {
      // A deployment without the API may return an HTML error page.
    }
    throw ReportError(message, response.statusCode);
  }

  dynamic _json(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes));

  Future<List<WasteReport>> reports({bool shared = false}) async {
    final rows = _json(
      await _request('GET', shared ? 'reports/map/' : 'reports/'),
    ) as List;
    return rows
        .map((row) => WasteReport.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<void> save(Map<String, dynamic> data, {int? id}) async {
    await _request(
      id == null ? 'POST' : 'PATCH',
      id == null ? 'reports/' : 'reports/$id/',
      data,
    );
  }

  Future<void> resolve(int id) async =>
      await _request('POST', 'reports/$id/resolve/', {});
  Future<void> delete(int id) async => await _request('DELETE', 'reports/$id/');
  Future<Uint8List> photo(int id) async =>
      (await _request('GET', 'reports/$id/photo/')).bodyBytes;
}
