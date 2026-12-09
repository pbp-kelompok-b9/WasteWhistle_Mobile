class RewardDraft {
  const RewardDraft({
    required this.nama,
    required this.deskripsi,
    required this.kategori,
    required this.hargaPoin,
    required this.stok,
    required this.gambar,
    required this.levelMinimal,
  });

  final String nama;
  final String deskripsi;
  final String kategori;
  final int hargaPoin;
  final int stok;
  final String gambar;
  final int levelMinimal;

  Map<String, dynamic> toJson() => {
    'nama': nama,
    'deskripsi': deskripsi,
    'kategori': kategori,
    'harga_poin': hargaPoin,
    'stok': stok,
    'gambar': gambar,
    'level_minimal': levelMinimal,
  };
}

class Reward {
  const Reward({
    required this.id,
    required this.nama,
    required this.deskripsi,
    required this.kategori,
    required this.kategoriLabel,
    required this.hargaPoin,
    required this.stok,
    required this.gambar,
    required this.levelMinimal,
    required this.terkunci,
  });

  factory Reward.fromJson(Map<String, dynamic> json) {
    final rawFields = json['fields'];
    final fields = rawFields is Map<String, dynamic> ? rawFields : json;
    final rawId = json['pk'] ?? json['id'];

    return Reward(
      id: rawId == null ? '' : '$rawId',
      nama: _asString(fields['nama']),
      deskripsi: _asString(fields['deskripsi']),
      kategori: _asString(fields['kategori']),
      kategoriLabel: _asString(fields['kategori_label']),
      hargaPoin: _asInt(fields['harga_poin']),
      stok: _asInt(fields['stok']),
      gambar: _asString(fields['gambar']).trim(),
      levelMinimal: _asInt(fields['level_minimal'], fallback: 1),
      terkunci: fields['terkunci'] == true,
    );
  }

  final String id;
  final String nama;
  final String deskripsi;
  final String kategori;
  final String kategoriLabel;
  final int hargaPoin;
  final int stok;
  final String gambar;
  final int levelMinimal;
  final bool terkunci;

  String get labelKategori {
    switch (kategori) {
      case 'transportasi':
        return 'Transportasi';
      case 'belanja':
        return 'Belanja';
      case 'lingkungan':
        return 'Lingkungan';
      case 'acara':
        return 'Acara';
      case 'lainnya':
        return 'Lainnya';
      default:
        return kategoriLabel.isNotEmpty ? kategoriLabel : 'Lainnya';
    }
  }
}

String _asString(Object? value) => value == null ? '' : value.toString();

int _asInt(Object? value, {int fallback = 0}) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse('${value ?? ''}') ?? fallback;
}
