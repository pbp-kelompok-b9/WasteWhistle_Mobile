import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wastewhistle_mobile/services/rewards_api.dart';

void main() {
  test('getRewards memakai endpoint staging dan mengirim token', () async {
    late http.Request request;
    final api = RewardsApi(
      baseUrl: 'http://localhost:8000',
      client: MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode([
            {
              'id': 7,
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
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final rewards = await api.getRewards(
      kategori: 'belanja',
      maksPoin: 500,
      token: 'abc123',
    );

    expect(request.method, 'GET');
    expect(request.url.path, '/reward-api/v1/rewards/');
    expect(request.url.queryParameters, {
      'kategori': 'belanja',
      'maks_poin': '500',
    });
    expect(request.headers['Authorization'], 'Token abc123');
    expect(rewards.single.nama, 'Voucher Belanja');
    expect(rewards.single.hargaPoin, 150);
  });

  test('getMyRewards memakai endpoint /me/ dan mem-parsing ringkasan', () async {
    late http.Request request;
    final api = RewardsApi(
      baseUrl: 'http://localhost:8000',
      client: MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode({
            'authenticated': true,
            'total_poin': 420,
            'level': 2,
            'poin_ke_level_berikutnya': 80,
            'dots': [true, true, true, false],
            'redemptions': [
              {
                'id': 3,
                'nama': 'Voucher Belanja',
                'gambar': '',
                'tanggal': '2026-12-08',
                'kode': 'WW-ABC123',
                'poin_dipakai': 150,
              },
            ],
            'transaksi': [],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final summary = await api.getMyRewards(token: 'abc123');

    expect(request.method, 'GET');
    expect(request.url.path, '/reward-api/v1/rewards/me/');
    expect(request.headers['Authorization'], 'Token abc123');
    expect(summary.totalPoin, 420);
    expect(summary.level, 2);
    expect(summary.redemptions.single.kode, 'WW-ABC123');
    expect(summary.redemptions.single.tanggal, '8 Des 2026');
  });

  test('redeemReward POST ke endpoint /redeem/', () async {
    late http.Request request;
    final api = RewardsApi(
      baseUrl: 'http://localhost:8000',
      client: MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode({
            'message': 'Berhasil menukar. Kode vouchermu: WW-ABC123',
            'kode': 'WW-ABC123',
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final message = await api.redeemReward('7', token: 'abc123');

    expect(request.method, 'POST');
    expect(request.url.path, '/reward-api/v1/rewards/7/redeem/');
    expect(request.headers['Authorization'], 'Token abc123');
    expect(message, contains('WW-ABC123'));
  });
}
