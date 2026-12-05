import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wastewhistle_mobile/main.dart';
import 'package:wastewhistle_mobile/screens/rewards.dart';

void main() {
  testWidgets(
    'Tombol Reporting mempertahankan tab asal dan dapat membuka tab lain',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      expect(find.text('Selamat datang di Waste Whistle!'), findsOneWidget);
      await tester.tap(find.text('Bank Sampah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lapor Sampah'));
      await tester.pumpAndSettle();
      expect(find.text('Laporan Saya'), findsOneWidget);
      expect(find.text('Masuk dengan akun WasteWhistle'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Direktori Bank Sampah'), findsOneWidget);
      await tester.tap(find.text('Lapor Sampah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edukasi').last);
      await tester.pumpAndSettle();
      expect(find.text('Edukasi Sampah'), findsOneWidget);
      await tester.tap(find.text('Hadiah').last);
      await tester.pumpAndSettle();
      expect(find.byType(RewardsPage), findsOneWidget);
    },
  );
}
