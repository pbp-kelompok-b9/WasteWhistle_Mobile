import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../services/auth_state.dart';
import '../widgets/bottom_navigation.dart';
import 'education/education.dart';
import 'login_screen.dart';
import 'report_waste.dart';
import 'rewards.dart';
import 'waste_bank_screen.dart';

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
    final isLoggedIn = context.watch<AuthState>().isLoggedIn;
    return Scaffold(
      // === Top bar ===
      appBar: AppBar
      (
        centerTitle: false,
        title: InkWell(
            borderRadius: BorderRadius.circular(8), // Cleans up the splash shape corners
            onTap: () {setState(() => _currentIndex = 0 );},
            child: Padding
            (
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row
                (
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: 
                    [
                        SvgPicture.asset
                        (
                            'assets/icons/favicon.svg',
                            height: 24,
                            width: 24,
                        ),
                        const SizedBox(width: 8),
                        const Flexible(
                          child: Text(
                            "Waste Whistle",
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                ),
              ),
            ),
        ),
        actions: [
          if (isLoggedIn)
            IconButton(
              tooltip: 'Keluar',
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await context.read<AuthState>().logout();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Berhasil keluar.')),
                );
              },
            )
          else
            IconButton(
              tooltip: 'Masuk',
              icon: const Icon(Icons.login),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              },
            ),
        ],
        backgroundColor: Theme.of(context).colorScheme.secondary,
        foregroundColor: Colors.black,
      ),
      floatingActionButton: FloatingActionButton.extended
      (
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ReportWastePage())),
          tooltip: "Lapor Sampah",
          icon: const Icon(Icons.campaign),
          label: const Text("Lapor Sampah"),
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Theme.of(context).colorScheme.secondary,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),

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
