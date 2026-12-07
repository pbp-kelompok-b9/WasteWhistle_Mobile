import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wastewhistle_mobile/main.dart';
import 'package:wastewhistle_mobile/models/education/daily_quiz.dart';
import 'package:wastewhistle_mobile/screens/rewards.dart';
import 'package:wastewhistle_mobile/services/api_client.dart';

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

void main() {
  testWidgets(
    'Tab membuka modul yang sesuai dan Reporting kembali ke tab asal',
    (tester) async {
      await tester.pumpWidget(MyApp(apiClient: _mockApiClient()));
      await tester.pumpAndSettle();
      expect(find.text('Selamat datang di Waste Whistle!'), findsOneWidget);

      await tester.tap(find.text('Bank Sampah'));
      await tester.pumpAndSettle();
      expect(find.text('Direktori Bank Sampah'), findsOneWidget);

      await tester.tap(find.text('Lapor Sampah'));
      await tester.pumpAndSettle();
      expect(find.text('Lapor Timbunan Sampah'), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Direktori Bank Sampah'), findsOneWidget);

      await tester.tap(find.text('Edukasi').last);
      await tester.pumpAndSettle();
      expect(find.text('Edukasi Sampah'), findsOneWidget);

      await tester.tap(find.text('Hadiah').last);
      await tester.pumpAndSettle();
      expect(find.byType(RewardsPage), findsOneWidget);
    },
  );

  testWidgets('Formulir muat di ponsel dan Batal kembali ke beranda', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MyApp(apiClient: _mockApiClient()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lapor Sampah'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField).first, 'Sampah di halte');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Batal').hitTestable(),
      find.byType(ListView),
      const Offset(0, -260),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(
            find.byWidgetPredicate((widget) => widget is FilledButton),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang di Waste Whistle!'), findsOneWidget);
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

  testWidgets('Staff login menampilkan kontrol CRUD Edukasi dan logout menyembunyikannya', (
    tester,
  ) async {
    await tester.pumpWidget(MyApp(apiClient: _mockApiClient()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edukasi'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah panduan'), findsNothing);

    await tester.tap(find.byTooltip('Masuk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'staff');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah panduan'), findsOneWidget);

    await tester.tap(find.byTooltip('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah panduan'), findsNothing);
  });
}
