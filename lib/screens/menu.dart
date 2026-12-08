import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../services/auth_state.dart';
import '../widgets/bottom_navigation.dart';
import '../widgets/comment_section.dart';
import '../widgets/map_section.dart';
import '../widgets/stat_card.dart';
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
  int _currentIndex = 0;

  final GlobalKey<CommentSectionState> _commentSectionKey =
      GlobalKey<CommentSectionState>();

  Future<void> _handleRefresh() async {
    await _commentSectionKey.currentState?.refreshComments();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) {
      return 'Selamat Pagi';
    } else if (hour >= 11 && hour < 15) {
      return 'Selamat Siang';
    } else if (hour >= 15 && hour < 18) {
      return 'Selamat Sore';
    } else {
      return 'Selamat Malam';
    }
  }

  Widget _buildHomeTab(String activeUsername, bool isStaff) {
    return RefreshIndicator(
      color: Theme.of(context).colorScheme.primary,
      onRefresh: _handleRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFFE2EDE6),
                width: 1,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12002115),
                  blurRadius: 12,
                  spreadRadius: 1,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              '${_getGreeting()}, $activeUsername!',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: const Color(0xFF101F19),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const DashboardStatCard(),
          const SizedBox(height: 16),
          WasteMapSection(isStaff: isStaff),
          const SizedBox(height: 20),
          CommentSection(
            key: _commentSectionKey,
            username: activeUsername,
            isStaff: isStaff,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthState>();
    final isLoggedIn = authState.isLoggedIn;
    final activeUsername = authState.username ?? widget.initialUsername;
    final isStaff = authState.isStaff || widget.isStaff;

    final List<Widget> pages = [
      _buildHomeTab(activeUsername, isStaff),
      const WasteBankPage(),
      const EducationPage(),
      const RewardsPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => _currentIndex = 0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  'assets/icons/favicon.svg',
                  height: 24,
                  width: 24,
                ),
                const SizedBox(width: 8),
                const Flexible(
                  child: Text(
                    'Waste Whistle',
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
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final tab = await Navigator.push<int>(
            context,
            MaterialPageRoute(builder: (_) => ReportWastePage(tabIndex: _currentIndex)),
          );
          if (mounted && tab != null) setState(() => _currentIndex = tab);
        },
        tooltip: 'Lapor Sampah',
        icon: const Icon(Icons.campaign),
        label: const Text('Lapor Sampah'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.secondary,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}
