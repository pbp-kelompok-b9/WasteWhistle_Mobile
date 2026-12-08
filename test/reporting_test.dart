import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:wastewhistle_mobile/reporting/report_photo.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wastewhistle_mobile/reporting/report_api.dart';
import 'package:wastewhistle_mobile/screens/report_waste.dart';

void main() {
  testWidgets(
    'Login, validasi, pilih titik, pratinjau, retry dan riwayat di ponsel',
    (tester) async {
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rows = <Map<String, dynamic>>[];
      final sends = <Map<String, dynamic>>[];
      final api = ReportApi(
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
      await tester.pumpWidget(MaterialApp(home: ReportWastePage(api: api)));
      await tester.enterText(find.byType(TextField).first, 'warga');
      await tester.enterText(find.byType(TextField).last, 'sandi');
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada laporan.'), findsOneWidget);
      await tester.tap(find.text('Tambah laporan'));
      await tester.pumpAndSettle();
      Future<void> tapText(String text) async {
        final button = find.text(text).last;
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      await tapText('Lihat pratinjau');
      expect(find.text('Wajib diisi.'), findsWidgets);
      final title = find.widgetWithText(TextFormField, 'Judul Laporan *');
      await tester.ensureVisible(title);
      await tester.enterText(title, 'Sampah di halte');
      await tapText('Pilih titik tengah');
      final description = find.widgetWithText(
        TextFormField,
        'Deskripsi Tambahan *',
      );
      await tester.ensureVisible(description);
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
      final api = ReportApi(
        client: MockClient((req) async {
          calls.add('${req.method} ${req.url.path}');
          if (calls.length == 1) {
            return http.Response('{"token":"x","can_moderate":true}', 200);
          }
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
      await api.login('staf', 'sandi');
      expect(api.canModerate, isTrue);
      await api.reports(shared: true);
      await api.save({'title': 'Baru', 'photo': null}, id: 7);
      await api.resolve(7);
      expect(await api.photo(7), [1, 2, 3]);
      await api.delete(7);
      expect(calls, [
        'POST /api/v1/auth/token/',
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
      final row = <String, dynamic>{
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
      };
      var deleted = false;
      final api = ReportApi(
        client: MockClient((req) async {
          final path = req.url.path;
          if (path.endsWith('/auth/token/')) {
            return http.Response('{"token":"staff","can_moderate":true}', 200);
          }
          if (req.method == 'PATCH') {
            final body = jsonDecode(req.body) as Map;
            expect(body.containsKey('photo'), isTrue);
            expect(body['photo'], isNull);
            row['title'] = body['title'];
            row['has_photo'] = false;
            return http.Response(jsonEncode(row), 200);
          }
          if (req.method == 'DELETE') {
            deleted = true;
            return http.Response('', 204);
          }
          if (path.endsWith('/resolve/')) {
            row['is_resolved'] = true;
            return http.Response('{}', 200);
          }
          return http.Response(
            jsonEncode(
              deleted
                  ? []
                  : [
                      {...row, 'is_mine': !path.endsWith('/map/')},
                    ],
            ),
            200,
          );
        }),
      );
      await api.login('staff', 'sandi');
      await tester.pumpWidget(MaterialApp(home: ReportWastePage(api: api)));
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
      await tap('Tampilkan laporan semua warga');
      expect(find.text('Edit'), findsNothing);
      await tap('Tandai selesai');
      await tap('Ya, selesai');
      expect(find.text('Selesai'), findsOneWidget);
      await tap('Hapus');
      await tap('Batal');
      expect(deleted, isFalse);
      await tap('Hapus');
      await tap('Ya, hapus');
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
