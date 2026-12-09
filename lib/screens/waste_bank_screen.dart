import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:wastewhistle_mobile/models/waste_bank.dart';
import 'package:wastewhistle_mobile/services/auth_state.dart';
import 'package:wastewhistle_mobile/services/directory_api_client.dart';
import 'package:wastewhistle_mobile/widgets/auth_guard.dart';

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

  Future<void> _openEditForm(WasteBank bank) async {
    if (bank.id == null) {
      _showMessage('Bank sampah ini tidak memiliki ID yang valid.');
      return;
    }

    final wasUpdated = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => WasteBankFormPage(wasteBank: bank),
      ),
    );
    if (wasUpdated == true && mounted) {
      await _reload();
    }
  }

  Future<void> _deleteWasteBank(WasteBank bank) async {
    if (bank.id == null) {
      _showMessage('Bank sampah ini tidak memiliki ID yang valid.');
      return;
    }
    if (!await ensureLoggedIn(context) || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Hapus bank sampah?'),
        content: Text('"${bank.name}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final token = context.read<AuthState>().token;
    if (token == null) {
      _showMessage('Sesi login tidak tersedia.');
      return;
    }

    try {
      await context.read<ApiClient>().deleteWasteBank(bank.id!, token: token);
      if (!mounted) return;
      await _reload();
      if (mounted) _showMessage('Bank sampah berhasil dihapus.');
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        await context.read<AuthState>().logout();
      }
      if (mounted)
      {
        _showMessage('Gagal menghapus bank sampah (${error.statusCode}).');
      }
    } catch (_) {
      if (mounted) _showMessage('Tidak dapat terhubung ke server.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthState>();
    final canManageWasteBanks = authState.isStaff;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _reload,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(25, 25, 25, 70),
          child: FutureBuilder<List<WasteBank>>(
            future: _wastebanksFuture,
            builder: (context, snapshot) {
              final wastebanks = snapshot.data;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHero(wastebankCount: wastebanks?.length),
                  if (canManageWasteBanks) ...[
                    const SizedBox(height: 14),
                    _buildRegistrationBanner(),
                  ],
                  const SizedBox(height: 14),
                  _buildSearch(),
                  const SizedBox(height: 20),
                  Text(
                    'Daftar Bank Sampah',
                    style: GoogleFonts.plusJakartaSans(
                      color: _ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildWasteBanks(snapshot, canManageWasteBanks),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildWasteBanks(
    AsyncSnapshot<List<WasteBank>> snapshot,
    bool canManageWasteBanks,
  ) {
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
          style: TextStyle(fontSize: 14, color: _muted),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: filteredBanks
          .map(
            (bank) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _buildBankCard(
                bank,
                canManage: canManageWasteBanks && !bank.isOsm,
              ),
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
        : '$wastebankCount unit aktif di wilayahmu';

    return PageHero(
      caption: 'Direktori Bank Sampah',
      title: 'Bank Sampah Terdekat',
      subtitle: subtitle,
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

  Widget _buildBankCard(WasteBank bank, {required bool canManage}) {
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
              if (canManage) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _openEditForm(bank),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit'),
                      style: TextButton.styleFrom(
                        foregroundColor: _green,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 34),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus bank sampah',
                      onPressed: () => _deleteWasteBank(bank),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.redAccent,
                        size: 19,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      padding: EdgeInsets.zero,
                    ),
                  ],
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
          const SizedBox(width: 10),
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

const _green = Color(0xFF006C49);
const _ink = Color(0xFF131B2E);
const _muted = Color(0xFF697770);
