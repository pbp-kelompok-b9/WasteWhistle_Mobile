import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wastewhistle_mobile/main.dart';
import 'package:wastewhistle_mobile/models/education/daily_quiz.dart';
import 'package:wastewhistle_mobile/screens/menu.dart';
import 'package:wastewhistle_mobile/screens/report_waste.dart';
import 'package:wastewhistle_mobile/screens/rewards.dart';
import 'package:wastewhistle_mobile/services/api_client.dart';

class _MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

class _FakeHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeHttpClientRequest(url);

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _FakeHttpClientRequest(url);

  @override
  Future<HttpClientRequest> postUrl(Uri url) async =>
      _FakeHttpClientRequest(url);

  @override
  Future<HttpClientRequest> putUrl(Uri url) async =>
      _FakeHttpClientRequest(url);

  @override
  Future<HttpClientRequest> patchUrl(Uri url) async =>
      _FakeHttpClientRequest(url);

  @override
  Future<HttpClientRequest> deleteUrl(Uri url) async =>
      _FakeHttpClientRequest(url);

  @override
  void close({bool force = false}) {}
}

class _FakeHttpClientRequest extends Fake implements HttpClientRequest {
  _FakeHttpClientRequest(this.url);

  final Uri url;

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = -1;

  @override
  bool persistentConnection = true;

  @override
  Encoding encoding = utf8;

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  void add(List<int> data) {}

  @override
  Future<void> flush() async {}

  @override
  Future<HttpClientResponse> close() async => _FakeHttpClientResponse(url);
}

class _FakeHttpHeaders extends Fake implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void remove(String name, Object value) {}

  @override
  void removeAll(String name) {}

  @override
  void forEach(void Function(String name, List<String> values) action) {}

  @override
  String? value(String name) => null;
}

class _FakeHttpClientResponse extends Fake implements HttpClientResponse {
  _FakeHttpClientResponse(Uri url)
    : _body = utf8.encode(
        url.path.contains('/api/v1/reports')
            ? '[]'
            : jsonEncode({'results': []}),
      );

  final List<int> _body;

  @override
  int get statusCode => 200;

  @override
  int get contentLength => _body.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  HttpHeaders get headers => _FakeHttpHeaders();

  @override
  bool get isRedirect => false;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => 'OK';

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_body]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

ApiClient _mockApiClient() => ApiClient(
  client: MockClient((request) async {
    final path = request.url.path;
    if (path.endsWith('/auth/token/')) {
      return http.Response(jsonEncode({'token': 'test-token'}), 200);
    }
    if (path.endsWith('/auth/me/')) {
      return http.Response(
        jsonEncode({'username': 'staff', 'is_staff': true}),
        200,
      );
    }
    if (path.endsWith('/auth/logout/')) {
      return http.Response('', 204);
    }
    return http.Response(jsonEncode({'results': []}), 200);
  }),
);

Future<void> _loginAsStaff(WidgetTester tester) async {
  await tester.pumpWidget(MyApp(apiClient: _mockApiClient()));
  await tester.pumpAndSettle();

  // Logged-out users start on RegisterScreen via _AuthGate
  expect(find.byType(MyHomePage), findsNothing);

  final loginLink = find.textContaining('Masuk').last;
  await tester.ensureVisible(loginLink);
  await tester.pumpAndSettle();

  final linkRect = tester.getRect(loginLink);
  await tester.tapAt(Offset(linkRect.right - 12, linkRect.center.dy));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextFormField).at(0), 'staff');
  await tester.enterText(find.byType(TextFormField).at(1), 'secret');

  final submitBtn = find.widgetWithText(FilledButton, 'Masuk');
  await tester.ensureVisible(submitBtn);
  await tester.pumpAndSettle();
  await tester.tap(submitBtn);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    HttpOverrides.global = _MockHttpOverrides();
  });

  tearDown(() {
    HttpOverrides.global = null;
  });

  testWidgets('Reporting kembali ke tab asal dan dapat memilih tab lain', (
    tester,
  ) async {
    await _loginAsStaff(tester);

    await tester.tap(find.text('Bank Sampah').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Lapor Sampah'));
    await tester.pumpAndSettle();

    expect(find.byType(ReportWastePage), findsOneWidget);
    expect(find.text('Laporan Saya'), findsWidgets);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );

    await tester.tap(find.text('Edukasi').last);
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );

    await tester.tap(find.text('Hadiah').last);
    await tester.pumpAndSettle();
    expect(find.byType(RewardsPage), findsOneWidget);
  });

  test('DailyQuiz.fromJson memparsing status in_progress beserta answers', () {
    final quiz = DailyQuiz.fromJson({
      'status': 'in_progress',
      'total': 3,
      'questions': [
        {'id': 'q1', 'item_name': 'Daun kering'},
        {'id': 'q2', 'item_name': 'Botol plastik'},
        {'id': 'q3', 'item_name': 'Baterai'},
      ],
      'answers': {
        'q1': {'chosen': 'organik', 'correct': true, 'correct_bin': 'organik'},
      },
    });
    expect(quiz.status, 'in_progress');
    expect(quiz.total, 3);
    expect(quiz.answeredIds, {'q1'});
    expect(quiz.answers['q1']?.correct, isTrue);
    expect(quiz.answers['q1']?.correctBin, 'organik');
  });

  testWidgets(
    'Staff login menampilkan kontrol CRUD Edukasi dan logout mengembalikan ke auth gate',
    (tester) async {
      await _loginAsStaff(tester);

      await tester.tap(find.text('Edukasi'));
      await tester.pumpAndSettle();

      final guideTitle = find.text('Penanganan Sampah', skipOffstage: false);
      await tester.ensureVisible(guideTitle);
      await tester.pumpAndSettle();

      final guideHeader = find.widgetWithText(Row, 'Penanganan Sampah');
      final addGuide = find.descendant(
        of: guideHeader,
        matching: find.byTooltip('Tambah'),
      );
      expect(guideHeader, findsOneWidget);
      expect(addGuide, findsOneWidget);

      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();

      expect(find.byType(MyHomePage), findsNothing);
      expect(addGuide, findsNothing);
    },
  );
}
