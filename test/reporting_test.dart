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
