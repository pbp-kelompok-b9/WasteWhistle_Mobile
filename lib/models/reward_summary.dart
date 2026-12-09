class RewardSummary {
  const RewardSummary({
    required this.authenticated,
    required this.totalPoin,
    required this.level,
    required this.poinKeLevelBerikutnya,
    required this.dots,
    required this.redemptions,
  });

  factory RewardSummary.fromJson(Map<String, dynamic> json) {
    final rawDots = json['dots'];
    final rawRedemptions = json['redemptions'];

    return RewardSummary(
      authenticated: json['authenticated'] == true,
      totalPoin: _asInt(json['total_poin']),
      level: _asInt(json['level'], fallback: 1),
      poinKeLevelBerikutnya: _asInt(
        json['poin_ke_level_berikutnya'],
        fallback: 500,
      ),
      dots: rawDots is List
          ? rawDots.map((dot) => dot == true).toList(growable: false)
          : const <bool>[],
      redemptions: rawRedemptions is List
          ? rawRedemptions
                .whereType<Map<String, dynamic>>()
                .map(RewardRedemption.fromJson)
                .toList(growable: false)
          : const <RewardRedemption>[],
    );
  }

  final bool authenticated;
  final int totalPoin;
  final int level;
  final int poinKeLevelBerikutnya;
  final List<bool> dots;
  final List<RewardRedemption> redemptions;
}

class RewardRedemption {
  const RewardRedemption({
    required this.id,
    required this.nama,
    required this.gambar,
    required this.tanggal,
    required this.kode,
    required this.poinDipakai,
  });

  factory RewardRedemption.fromJson(Map<String, dynamic> json) {
    final rawId = json['pk'] ?? json['id'];
    return RewardRedemption(
      id: rawId == null ? '' : '$rawId',
      nama: _asString(json['nama']),
      gambar: _asString(json['gambar']).trim(),
      tanggal: _formatTanggal(json['tanggal']),
      kode: _asString(json['kode']).trim(),
      poinDipakai: _asInt(json['poin_dipakai']),
    );
  }

  final String id;
  final String nama;
  final String gambar;
  final String tanggal;
  final String kode;
  final int poinDipakai;
}

String _asString(Object? value) => value == null ? '' : value.toString();

String _formatTanggal(Object? value) {
  final raw = _asString(value).trim();
  if (raw.isEmpty) {
    return '';
  }
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) {
    return raw;
  }

  const bulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final lokal = parsed.toLocal();
  return '${lokal.day} ${bulan[lokal.month - 1]} ${lokal.year}';
}

int _asInt(Object? value, {int fallback = 0}) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse('${value ?? ''}') ?? fallback;
}
