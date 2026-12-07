import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../services/comment_api_client.dart';
import '../widgets/comment_section.dart';
import '../widgets/stat_card.dart';
import '../widgets/map_section.dart';

class ApiConfig {
  // Use 10.0.2.2 for Android emulator, localhost for iOS/web, or LAN IP for physical devices
  static const String baseUrl = 'http://10.0.2.2:8000';
  static String? authToken;
}

class MyHomePage extends StatefulWidget {
  final String initialUsername;
  final bool isStaff;

  const MyHomePage({
    super.key,
    this.initialUsername = 'Guest',
    this.isStaff = false,
  });

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final GlobalKey<CommentSectionState> _commentSectionKey =
      GlobalKey<CommentSectionState>();


  Future<void> _handleRefresh() async {
    await _commentSectionKey.currentState?.refreshComments();
  }

  String _getInitials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'G';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthState>();
    final activeUsername = authState.username ?? widget.initialUsername;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Waste Whistle',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF006C49),
          ),
        ),
        actions: [
          if (authState.isLoggedIn)
            IconButton(
              tooltip: 'Logout',
              icon: const Icon(Icons.logout, color: Color(0xFF191C1B)),
              onPressed: () => context.read<AuthState>().logout(),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFF006C49),
              child: Text(
                _getInitials(activeUsername),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: const Color(0xFF006C49),
        onRefresh: _handleRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            Text(
              'Halo, $activeUsername!',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF191C1B),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pantau laporan sampah dan titik daur ulang di sekitarmu.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: const Color(0xFF5A635E),
              ),
            ),
            const SizedBox(height: 16),

            const DashboardStatCard(),
            const SizedBox(height: 16),

            WasteMapSection(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Halaman peta interaktif belum terhubung.'),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),

            CommentSection(
              key: _commentSectionKey,
              username: activeUsername,
              isStaff: widget.isStaff,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Navigate to Lapor Sampah form
        },
        backgroundColor: const Color(0xFF006C49),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.campaign_outlined),
        label: Text(
          'Lapor Sampah',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
