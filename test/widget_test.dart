// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wastewhistle_mobile/main.dart';
import 'package:wastewhistle_mobile/models/education/daily_quiz.dart';
import 'package:wastewhistle_mobile/screens/menu.dart';
import 'package:wastewhistle_mobile/screens/rewards.dart';
import 'package:wastewhistle_mobile/services/api_client.dart';

import 'package:wastewhistle_mobile/main.dart';

Future<void> _loginAsStaff(WidgetTester tester) async {
  await tester.pumpWidget(MyApp(apiClient: _mockApiClient()));
  await tester.pumpAndSettle();

  // Logged-out users start on RegisterScreen via _AuthGate
  expect(find.byType(MyHomePage), findsNothing);

  final exactLogin = find.text('Masuk');
  if (exactLogin.evaluate().isNotEmpty) {
    await tester.tap(exactLogin.last);
  } else {
    await tester.tap(find.textContaining('Masuk').last);
  }
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextFormField).at(0), 'staff');
  await tester.enterText(find.byType(TextFormField).at(1), 'secret');
  await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Reporting kembali ke tab asal dan dapat memilih tab lain', (
    tester,
  ) async {
    await _loginAsStaff(tester);

    await tester.tap(find.text('Bank Sampah').last);
    await tester.pump();
    await tester.tap(find.byTooltip('Lapor Sampah'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Laporan Saya'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
    await tester.tap(find.byTooltip('Lapor Sampah'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Edukasi').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
    await tester.tap(find.text('Hadiah').last);
    await tester.pump();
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
