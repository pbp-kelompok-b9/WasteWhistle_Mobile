import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/page_hero.dart';

class WasteBankPage extends StatefulWidget {
  const WasteBankPage({super.key});

  @override
  State<WasteBankPage> createState() => _WasteBankPageState();
}

class _WasteBankPageState extends State<WasteBankPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  static const _banks = [
    _WasteBank(
      name: 'Bank Sampah Melati Bersih',
      address: 'Jl. Melati No. 12, RT 04/RW 02, Kebayoran',
    ),
    _WasteBank(
      name: 'Bank Sampah Sejahtera Indah',
      address: 'Jl. Dahlia Raya Blok C, Pasar Minggu',
    ),
    _WasteBank(
      name: 'Unit Daur Ulang Mandiri RW 07',
      address: 'Kompleks Griya Asri Pos RW 07',
    ),
  ];

  List<_WasteBank> get _filteredBanks => _banks
      .where(
        (bank) =>
            bank.name.toLowerCase().contains(_query.toLowerCase()) ||
            bank.address.toLowerCase().contains(_query.toLowerCase()),
      )
      .toList();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(25, 25, 25, 70),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHero(),
            const SizedBox(height: 12),
            _buildSearch(),
            const SizedBox(height: 14),
            Text(
              'Daftar Bank Sampah',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: const Color(0xFF101F19),
              ),
            ),
            const SizedBox(height: 16),
            ..._filteredBanks.map(
              (bank) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildBankCard(bank),
              ),
            ),
            if (_filteredBanks.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: _cardDecoration(),
                child: Text(
                  'Bank sampah tidak ditemukan.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 14, color: _muted),
                ),
              ),
            const SizedBox(height: 2),
            _buildRegistrationBanner(),
          ],
        ),
      ),
    );
  }

  Widget _buildHero() {
    return const PageHero(
      caption: 'Direktori Bank Sampah',
      title: 'Bank Sampah Terdekat',
      subtitle: '14 unit aktif di wilayahmu',
      icon: Icons.location_on,
    );
  }

  Widget _buildSearch() {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D002115),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 17, color: Color(0xFF42534D)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value.trim()),
              style: GoogleFonts.inter(fontSize: 14, color: _ink),
              decoration: InputDecoration(
                hintText: 'Cari nama bank sampah atau jalan...',
                hintStyle: GoogleFonts.inter(fontSize: 13, color: _muted),
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankCard(_WasteBank bank) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: () => _showMessage(bank.name),
        borderRadius: BorderRadius.circular(13),
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: _cardDecoration(radius: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                bank.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                bank.address,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(fontSize: 13, color: _muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRegistrationBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          colors: [Color(0xFFE2E9FF), Color(0xFFC5F7E4)],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 35,
            height: 35,
            decoration: const BoxDecoration(
              color: Color(0xFF10B981),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.add_location_alt_outlined,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Punya info bank sampah baru?',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Bantu peta lingkungan kita tetap lengkap',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFF42534D),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Material(
            color: _green,
            borderRadius: BorderRadius.circular(99),
            child: InkWell(
              onTap: () => _showMessage('Formulir pendaftaran segera hadir.'),
              borderRadius: BorderRadius.circular(99),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                child: Text(
                  '+ Daftar',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration({double radius = 14}) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(radius),
    boxShadow: const [
      BoxShadow(color: Color(0x0D002115), blurRadius: 8, offset: Offset(0, 2)),
    ],
  );
}

class _WasteBank {
  final String name;
  final String address;

  const _WasteBank({required this.name, required this.address});
}

const _green = Color(0xFF006C49);
const _ink = Color(0xFF131B2E);
const _muted = Color(0xFF697770);
