import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:wastewhistle_mobile/models/waste_bank.dart';
import 'package:wastewhistle_mobile/services/directory_api_client.dart';

import 'waste_bank_form.dart';

import '../widgets/page_hero.dart';

class WasteBankPage extends StatefulWidget {
  const WasteBankPage({super.key});

  @override
  State<WasteBankPage> createState() => _WasteBankPageState();
}

class _WasteBankPageState extends State<WasteBankPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  late Future<List<WasteBank>> _wastebanksFuture;
  bool _isReloading = false;

  @override
  void initState() {
    super.initState();
    _wastebanksFuture = context.read<ApiClient>().getWasteBanks();
  }

  Future<void> _reload() async {
    if (_isReloading) return;

    final future = context.read<ApiClient>().getWasteBanks();
    setState(() {
      _isReloading = true;
      _wastebanksFuture = future;
    });
    try {
      await future;
    } finally {
      if (mounted) setState(() => _isReloading = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openRegistrationForm() async {
    final wasCreated = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(builder: (_) => const WasteBankFormPage()),
    );
    if (wasCreated == true && mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _reload,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
          child: FutureBuilder<List<WasteBank>>(
            future: _wastebanksFuture,
            builder: (context, snapshot) {
              final wastebanks = snapshot.data;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHero(wastebankCount: wastebanks?.length),
                  const SizedBox(height: 12),
                  _buildRegistrationBanner(),
                  const SizedBox(height: 10),
                  _buildSearch(),
                  const SizedBox(height: 14),
                  Text(
                    'Daftar Bank Sampah',
                    style: GoogleFonts.plusJakartaSans(
                      color: _ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 9),
                  _buildWasteBanks(snapshot),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildWasteBanks(AsyncSnapshot<List<WasteBank>> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return _buildStatusCard(
        const CircularProgressIndicator(),
        message: 'Memuat daftar bank sampah...',
      );
    }

    if (snapshot.hasError) {
      final error = snapshot.error;
      final message = error is ApiException
          ? 'Gagal memuat data (${error.statusCode}).'
          : 'Gagal memuat daftar bank sampah.';
      return _buildStatusCard(
        Text(
          message,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 14, color: _muted),
        ),
        action: TextButton.icon(
          onPressed: _reload,
          icon: const Icon(Icons.refresh, size: 16),
          label: const Text('Coba lagi'),
        ),
      );
    }

    final filteredBanks = _filteredBanks(snapshot.data ?? const <WasteBank>[]);
    if (filteredBanks.isEmpty) {
      return _buildStatusCard(
        Text(
          _query.isEmpty
              ? 'Belum ada bank sampah yang tersedia.'
              : 'Bank sampah tidak ditemukan.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 14, color: _muted),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: filteredBanks
          .map(
            (bank) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildBankCard(bank),
            ),
          )
          .toList(),
    );
  }

  List<WasteBank> _filteredBanks(List<WasteBank> banks) {
    final query = _query.toLowerCase();
    return banks
        .where(
          (bank) =>
              bank.name.toLowerCase().contains(query) ||
              bank.address.toLowerCase().contains(query),
        )
        .toList();
  }

  Widget _buildStatusCard(Widget content, {Widget? action, String? message}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (content is CircularProgressIndicator)
            SizedBox(width: 24, height: 24, child: content)
          else
            content,
          if (message != null) ...[
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 14, color: _muted),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 4), action],
        ],
      ),
    );
  }

  Widget _buildHero({int? wastebankCount}) {
    final subtitle = wastebankCount == null
        ? 'Direktori bank sampah dari API'
        : '$wastebankCount Unit Aktif di Wilayahmu';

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
                    fontSize: 10,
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
              fontSize: 22,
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
                subtitle,
                style: GoogleFonts.inter(
                  color: const Color(0xFFC9F2E0),
                  fontSize: 11,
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
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Muat ulang daftar bank sampah',
            onPressed: _isReloading ? null : _reload,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            icon: _isReloading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildBankCard(WasteBank bank) {
    final contactNumber = bank.contactNumber?.trim();
    final email = bank.email?.trim();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: null,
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
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                bank.address,
                style: GoogleFonts.inter(fontSize: 14, color: _muted),
              ),
              if (contactNumber != null && contactNumber.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  'Kontak: $contactNumber',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(fontSize: 12, color: _muted),
                ),
              ],
              if (email != null && email.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  'Email: $email',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(fontSize: 12, color: _muted),
                ),
              ],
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
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Bantu peta lingkungan kita tetap lengkap',
                  style: GoogleFonts.inter(
                    fontSize: 10,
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
              onTap: _openRegistrationForm,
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
                    fontSize: 10,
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

const _green = Color(0xFF006C49);
const _ink = Color(0xFF131B2E);
const _muted = Color(0xFF697770);
