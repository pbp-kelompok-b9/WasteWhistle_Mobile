import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:wastewhistle_mobile/services/api_client.dart';
import 'package:wastewhistle_mobile/services/auth_state.dart';
import 'package:wastewhistle_mobile/services/report_api_client.dart';
import 'package:wastewhistle_mobile/screens/report_waste.dart';
import 'package:wastewhistle_mobile/widgets/reporting/report_photo.dart';

Future<AuthState> _loggedInAuthState({
  required String token,
  required String username,
  required bool isStaff,
}) async {
  final api = ApiClient(
    client: MockClient((request) async {
      if (request.url.path.endsWith('/auth/token/')) {
        return http.Response(jsonEncode({'token': token}), 200);
      }
      if (request.url.path.endsWith('/auth/me/')) {
        return http.Response(jsonEncode({'is_staff': isStaff}), 200);
      }
      return http.Response('', 404);
    }),
  );
  final authState = AuthState(api);
  await authState.login(username, 'sandi');
  return authState;
}

void main() {
  testWidgets(
    'Login, validasi, pilih titik, pratinjau, retry dan riwayat di ponsel',
    (tester) async {
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rows = [<String, dynamic>{}]..clear();
      final sends = [<String, dynamic>{}]..clear();
      final api = ReportApiClient(
        client: MockClient((req) async {
          if (req.url.path.endsWith('auth/token/')) {
            return http.Response('{"token":"demo","can_moderate":false}', 200);
          }
          expect(req.headers['Authorization'], 'Token demo');
          if (req.method == 'GET') return http.Response(jsonEncode(rows), 200);
          final payload = jsonDecode(req.body) as Map<String, dynamic>;
          sends.add(payload);
          if (sends.length == 1) {
            return http.Response('{"detail":"Silakan coba lagi."}', 503);
          }
          rows.add({
            ...payload,
            'id': 7,
            'is_mine': true,
            'created_at': '2026-12-01T19:05:00Z',
          });
          return http.Response(jsonEncode(rows.last), 201);
        }),
      );
      final authApi = ApiClient(
        client: MockClient((req) async {
          if (req.url.path.endsWith('/auth/token/')) {
            return http.Response('{"token":"demo"}', 200);
          }
          if (req.url.path.endsWith('/auth/me/')) {
            return http.Response('{"is_staff":false}', 200);
          }
          return http.Response('', 204);
        }),
      );
      final authState = AuthState(authApi);
      addTearDown(authState.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: authState,
          child: MaterialApp(home: ReportWastePage(api: api)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'warga');
      await tester.enterText(find.byType(TextField).last, 'sandi');
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada laporan.'), findsOneWidget);
      await tester.tap(find.text('Tambah laporan'));
      await tester.pumpAndSettle();

      Future<void> scrollTo(Finder finder) async {
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        while (finder.evaluate().isEmpty &&
            position.pixels < position.maxScrollExtent) {
          position.jumpTo(
            (position.pixels + 300).clamp(0.0, position.maxScrollExtent),
          );
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(finder.last);
        await tester.pumpAndSettle();
      }

      Future<void> tapText(String text) async {
        final finder = find.text(text);
        await scrollTo(finder);
        await tester.tap(finder.last);
        await tester.pumpAndSettle();
      }

      await tapText('Lihat pratinjau');
      expect(find.text('Wajib diisi.'), findsWidgets);

      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();

      await tapText('Pilih titik tengah');

      final title = find.widgetWithText(TextFormField, 'Judul Laporan *');
      await scrollTo(title);
      await tester.enterText(title, 'Sampah di halte');

      final description = find.widgetWithText(
        TextFormField,
        'Deskripsi Tambahan *',
      );
      await scrollTo(description);
      await tester.enterText(description, 'Botol plastik menutup saluran.');

      await tapText('Lihat pratinjau');
      expect(find.text('Pratinjau laporan'), findsOneWidget);
      expect(sends, isEmpty);
      await tapText('Kirim laporan');
      expect(find.text('Silakan coba lagi.'), findsOneWidget);
      await tapText('Lihat pratinjau');
      await tapText('Kirim laporan');
      expect(sends.length, 2);
      expect(sends.first['submission_id'], sends.last['submission_id']);
      expect(sends.last['latitude'], '-6.208800');
      expect(find.text('Sampah di halte'), findsOneWidget);
      expect(find.text('02/12/2026 · 02:05 WIB'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Klien mengirim edit, resolve, hapus dan akses foto ke rute Django',
    () async {
      final calls = <String>[];
      final api = ReportApiClient(
        client: MockClient((req) async {
          calls.add('${req.method} ${req.url.path}');
          expect(req.headers['Authorization'], 'Token x');
          if (req.method == 'PATCH') {
            expect(jsonDecode(req.body)['photo'], isNull);
          }
          if (req.url.path.endsWith('/map/')) return http.Response('[]', 200);
          if (req.url.path.endsWith('/photo/')) {
            return http.Response.bytes([1, 2, 3], 200);
          }
          return http.Response('', 204);
        }),
      );
      api.useSession(token: 'x', canModerate: true);
      expect(api.canModerate, isTrue);
      await api.getReports(shared: true);
      await api.updateReport(7, {'title': 'Baru', 'photo': null});
      await api.resolveReport(7);
      expect(await api.getReportPhoto(7), [1, 2, 3]);
      await api.deleteReport(7);
      expect(calls, [
        'GET /api/v1/reports/map/',
        'PATCH /api/v1/reports/7/',
        'POST /api/v1/reports/7/resolve/',
        'GET /api/v1/reports/7/photo/',
        'DELETE /api/v1/reports/7/',
      ]);
      api.signOut();
      expect(api.signedIn, isFalse);
    },
  );
  testWidgets(
    'Staf dapat tindak lanjut laporan warga, pemilik dapat edit dan hapus foto',
    (tester) async {
      final row = [<String, dynamic>{}]..clear();
      row.add({
        'id': 8,
        'title': 'Dekat jembatan',
        'description': 'Botol plastik',
        'latitude': '-6.210000',
        'longitude': '106.800000',
        'created_at': '2026-12-01T19:05:00Z',
        'is_resolved': false,
        'location_note': 'Di halte',
        'has_photo': true,
        'is_mine': true,
      });
      final item = row.first;
      var deleted = false;
      final api = ReportApiClient(
        client: MockClient((req) async {
          final path = req.url.path;
          if (path.endsWith('/auth/token/')) {
            return http.Response('{"token":"staff","can_moderate":true}', 200);
          }
          if (req.method == 'PATCH') {
            final body = jsonDecode(req.body) as Map;
            expect(body.containsKey('photo'), isTrue);
            expect(body['photo'], isNull);
            item['title'] = body['title'];
            item['has_photo'] = false;
            return http.Response(jsonEncode(item), 200);
          }
          if (req.method == 'DELETE') {
            deleted = true;
            return http.Response('', 204);
          }
          if (path.endsWith('/resolve/')) {
            item['is_resolved'] = true;
            return http.Response('{}', 200);
          }
          return http.Response(
            jsonEncode(
              deleted
                  ? []
                  : [
                      {...item, 'is_mine': !path.endsWith('/map/')},
                    ],
            ),
            200,
          );
        }),
      );
      api.useSession(token: 'staff', canModerate: true);
      final authState = await _loggedInAuthState(
        token: 'staff',
        username: 'staff',
        isStaff: true,
      );
      addTearDown(authState.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: authState,
          child: MaterialApp(home: ReportWastePage(api: api)),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String text) async {
        final target = find.text(text).last;
        await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('Edit');
      final title = find.widgetWithText(TextFormField, 'Judul Laporan *');
      await tester.ensureVisible(title);
      await tester.enterText(title, 'Sampah jembatan');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tap('Hapus foto');
      await tap('Lihat pratinjau');
      await tap('Simpan perubahan');
      expect(find.text('Sampah jembatan'), findsOneWidget);
      await tap('Semua Warga');
      expect(find.text('Edit'), findsNothing);
      await tap('Selesai');
      await tap('Selesai');
      expect(find.text('Selesai'), findsOneWidget);
      await tap('Hapus');
      await tap('Batal');
      expect(deleted, isFalse);
      await tap('Hapus');
      await tap('Hapus');
      expect(deleted, isTrue);
      expect(find.text('Belum ada laporan.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Galeri dapat dibatalkan dan foto terpilih siap dikirim', (
    tester,
  ) async {
    const gallery = MethodChannel('wastewhistle/reporting/photo');
    final messenger = tester.binding.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMethodCallHandler(gallery, null));
    messenger.setMockMethodCallHandler(gallery, (call) async => null);
    expect(await pickReportPhoto(), isNull);
    final input = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAACAAAAAYCAIAAAAUMWhjAAAANElEQVR4nGPUWBDFQEvARFPTGUYtIAKMxgFBMBpEBMFoEBEEo0FEEIwGEUEwGkQEAc2DCAAutwFS4XZ3AQAAAABJRU5ErkJggg==',
    );
    messenger.setMockMethodCallHandler(gallery, (call) async => input);
    final photo = await tester.runAsync(pickReportPhoto);
    expect(photo, isNotNull);
    expect(photo!.take(4), [137, 80, 78, 71]);
    expect(photo.length, lessThanOrEqualTo(1536 * 1024));
  });
}
