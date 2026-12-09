import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:wastewhistle_mobile/screens/rewards.dart';
import 'package:wastewhistle_mobile/screens/rewards/reward_form.dart';
import 'package:wastewhistle_mobile/services/api_client.dart';
import 'package:wastewhistle_mobile/services/auth_state.dart';
import 'package:wastewhistle_mobile/config.dart';
import 'package:wastewhistle_mobile/services/rewards_api.dart';
import 'package:wastewhistle_mobile/widgets/rewards/reward_card.dart';
import 'package:wastewhistle_mobile/widgets/rewards/reward_image.dart';

RewardsApi _api() {
  return RewardsApi(
    baseUrl: 'http://localhost:8000',
    client: MockClient((request) async {
      if (request.url.path.endsWith('/me/')) {
        return http.Response(
          jsonEncode({
            'authenticated': false,
            'total_poin': 1000,
            'level': 4,
            'poin_ke_level_berikutnya': 220,
            'dots': [
              true,
              true,
              true,
              true,
              true,
              false,
              false,
              false,
              false,
              false,
            ],
            'redemptions': [],
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode([
          {
            'id': 1,
            'nama': 'Voucher Belanja',
            'deskripsi': 'Diskon belanja',
            'kategori': 'belanja',
            'kategori_label': 'Belanja',
            'harga_poin': 150,
            'stok': 3,
            'gambar': '',
            'level_minimal': 1,
            'terkunci': false,
          },
          {
            'id': 2,
            'nama': 'Voucher Transportasi',
            'deskripsi': 'Transportasi gratis',
            'kategori': 'transportasi',
            'kategori_label': 'Transportasi',
            'harga_poin': 250,
            'stok': 2,
            'gambar': '',
            'level_minimal': 1,
            'terkunci': false,
          },
        ]),
        200,
      );
    }),
  );
}

void main() {
  testWidgets('layout rewards mengikuti desain baru', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthState(
          ApiClient(client: MockClient((_) async => http.Response('{}', 200))),
        ),
        child: MaterialApp(
          home: Scaffold(body: RewardsPage(api: _api())),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Rewards & Voucher'), findsOneWidget);
    expect(find.text('Terapkan'), findsOneWidget);
    expect(find.byType(RewardCard), findsNWidgets(2));

    final first = tester.getTopLeft(find.byType(RewardCard).at(0));
    final second = tester.getTopLeft(find.byType(RewardCard).at(1));
    expect(first.dy, second.dy);
    expect(second.dx, greaterThan(first.dx));
  });

  testWidgets('form tambah hadiah tampil dan memvalidasi field wajib', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = AuthState(
      ApiClient(client: MockClient((_) async => http.Response('{}', 200))),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: MaterialApp(home: RewardFormPage(api: _api())),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final scrollable = find.byType(Scrollable).first;
    final saveButton = find.widgetWithText(FilledButton, 'Tambah Hadiah');
    await tester.scrollUntilVisible(saveButton, 300, scrollable: scrollable);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Bagian ini wajib diisi.'),
      -300,
      scrollable: scrollable,
    );
    expect(find.text('Bagian ini wajib diisi.'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Masukkan angka.'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Masukkan angka.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('rewardImageUrl membungkus gambar dengan proxy backend', () {
    final url = rewardImageUrl('https://example.com/gambar cantik.png');

    expect(url, startsWith('$apiBaseUrl/reward-api/v1/image-proxy/?url='));
    expect(
      Uri.parse(url).queryParameters['url'],
      'https://example.com/gambar cantik.png',
    );
    expect(rewardImageUrl(''), isEmpty);
    expect(
      rewardImageUrl(
        '$apiBaseUrl/reward-api/v1/image-proxy/?url=https%3A%2F%2Fexample.com%2Fa.png',
      ),
      contains('/reward-api/v1/image-proxy/'),
    );
  });
}
