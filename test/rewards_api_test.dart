import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wastewhistle_mobile/models/reward.dart';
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

  test(
    'getMyRewards memakai endpoint /me/ dan mem-parsing ringkasan',
    () async {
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
    },
  );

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

  test('createReward POST draft hadiah dengan token staff', () async {
    late http.Request request;
    final api = RewardsApi(
      baseUrl: 'http://localhost:8000',
      client: MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode({
            'id': 9,
            'nama': 'Voucher Baru',
            'deskripsi': 'Deskripsi',
            'kategori': 'belanja',
            'kategori_label': 'Belanja',
            'harga_poin': 100,
            'stok': 2,
            'gambar': '',
            'level_minimal': 1,
            'terkunci': false,
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    const draft = RewardDraft(
      nama: 'Voucher Baru',
      deskripsi: 'Deskripsi',
      kategori: 'belanja',
      hargaPoin: 100,
      stok: 2,
      gambar: '',
      levelMinimal: 1,
    );

    final created = await api.createReward(draft, token: 'abc123');

    expect(request.method, 'POST');
    expect(request.url.path, '/reward-api/v1/rewards/');
    expect(request.headers['Authorization'], 'Token abc123');
    expect(request.headers['Content-Type'], contains('application/json'));
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    expect(body['nama'], 'Voucher Baru');
    expect(body['harga_poin'], 100);
    expect(body['kategori'], 'belanja');
    expect(created.id, '9');
  });

  test('updateReward PUT ke detail hadiah', () async {
    late http.Request request;
    final api = RewardsApi(
      baseUrl: 'http://localhost:8000',
      client: MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode({
            'id': 7,
            'nama': 'Voucher Diubah',
            'deskripsi': '',
            'kategori': 'acara',
            'kategori_label': 'Acara',
            'harga_poin': 250,
            'stok': 4,
            'gambar': '',
            'level_minimal': 2,
            'terkunci': false,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    const draft = RewardDraft(
      nama: 'Voucher Diubah',
      deskripsi: '',
      kategori: 'acara',
      hargaPoin: 250,
      stok: 4,
      gambar: '',
      levelMinimal: 2,
    );

    final updated = await api.updateReward('7', draft, token: 'abc123');

    expect(request.method, 'PUT');
    expect(request.url.path, '/reward-api/v1/rewards/7/');
    expect(request.headers['Authorization'], 'Token abc123');
    expect(updated.nama, 'Voucher Diubah');
    expect(updated.stok, 4);
  });

  test('deleteReward DELETE ke detail hadiah', () async {
    late http.Request request;
    final api = RewardsApi(
      baseUrl: 'http://localhost:8000',
      client: MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode({'message': 'Hadiah "Voucher" dihapus.'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await api.deleteReward('7', token: 'abc123');

    expect(request.method, 'DELETE');
    expect(request.url.path, '/reward-api/v1/rewards/7/');
    expect(request.headers['Authorization'], 'Token abc123');
  });

  test('error validasi field ditampilkan sebagai pesan', () async {
    final api = RewardsApi(
      baseUrl: 'http://localhost:8000',
      client: MockClient((incoming) async {
        return http.Response(
          jsonEncode({
            'harga_poin': ['Harga poin harus lebih besar dari 0.'],
          }),
          400,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    const draft = RewardDraft(
      nama: 'Voucher',
      deskripsi: '',
      kategori: 'lainnya',
      hargaPoin: 0,
      stok: 0,
      gambar: '',
      levelMinimal: 1,
    );

    await expectLater(
      api.createReward(draft, token: 'abc123'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          contains('Harga poin'),
        ),
      ),
    );
  });
}
