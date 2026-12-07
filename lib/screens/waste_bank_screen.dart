import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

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
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHero(),
            const SizedBox(height: 12),
            _buildSearch(),
            const SizedBox(height: 10),
            _buildMap(),
            const SizedBox(height: 14),
            Text(
              'Daftar Bank Sampah',
              style: GoogleFonts.plusJakartaSans(
                color: _ink,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 9),
            ..._filteredBanks.map(
              (bank) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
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
                  style: GoogleFonts.inter(fontSize: 12, color: _muted),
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
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 11),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF07865F), Color(0xFF006148), Color(0xFF004B3A)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26002115),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.travel_explore,
                  color: Color(0xFFB9F6DA),
                  size: 11,
                ),
                const SizedBox(width: 4),
                Text(
                  'DIREKTORI BANK SAMPAH',
                  style: GoogleFonts.inter(
                    color: const Color(0xFFD2F6E7),
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Bank Sampah Terdekat',
            style: GoogleFonts.plusJakartaSans(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.55,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              const Icon(Icons.location_on, color: Color(0xFF8BE3BE), size: 12),
              const SizedBox(width: 3),
              Text(
                '14 Unit Aktif di Wilayahmu',
                style: GoogleFonts.inter(
                  color: const Color(0xFFC9F2E0),
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Container(
      height: 38,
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
              style: GoogleFonts.inter(fontSize: 11, color: _ink),
              decoration: InputDecoration(
                hintText: 'Cari nama bank sampah atau jalan...',
                hintStyle: GoogleFonts.inter(fontSize: 10, color: _muted),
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

  Widget _buildMap() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: SizedBox(
        height: 136,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/reporting/jakarta.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: const Color(0xFFE5ECE8),
                child: const Icon(Icons.map_outlined, color: _green, size: 36),
              ),
            ),
          ],
        ),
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
          constraints: const BoxConstraints(minHeight: 55),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: _cardDecoration(radius: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                bank.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                bank.address,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(fontSize: 8.5, color: _muted),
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
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Bantu peta lingkungan kita tetap lengkap',
                  style: GoogleFonts.inter(
                    fontSize: 8,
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
                    fontSize: 8,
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
