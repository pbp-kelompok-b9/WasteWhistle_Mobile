import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import '../widgets/bottom_navigation.dart';
import 'education.dart';
import 'report_waste.dart';
import 'rewards.dart';
import 'waste_bank_screen.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _currentIndex = 0;

  // Data user hasil fetch API (default sementara menggunakan nama variabel)
  String _username = 'username';

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    // TODO: Ganti dengan pemanggilan API user dari backend (Django DRF)
    // Contoh:
    // final userData = await apiClient.get('/api/user/');
    // setState(() {
    //   _username = userData['username'] ?? 'username';
    // });
  }

  String get _userInitial {
    final trimmed = _username.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed[0].toUpperCase();
  }

  Widget _buildCurrentPage() {
    switch (_currentIndex) {
      case 0:
        return HomeContent(username: _username);
      case 1:
        return const WasteBankPage();
      case 2:
        return const EducationPage();
      case 3:
        return const RewardsPage();
      default:
        return HomeContent(username: _username);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FF),
      // === Top bar ===
      appBar: AppBar(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 2,
        backgroundColor: const Color(0xFFFAF8FF),
        surfaceTintColor: Colors.transparent,
        foregroundColor: const Color(0xFF131B2E),
        title: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => _currentIndex = 0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  'assets/icons/favicon.svg',
                  height: 28,
                  width: 28,
                ),
                const SizedBox(width: 8),
                Text(
                  "Waste Whistle",
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: const Color(0xFF131B2E),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          const SizedBox(width: 8),
          // Profile avatar button (inisial dari _username)
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                // TODO: Navigate to Profile page
              },
              child: Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0x33006C49),
                    width: 2,
                  ),
                ),
                child: CircleAvatar(
                  backgroundColor: const Color(0xFFC3ECD7),
                  child: Text(
                    _userInitial,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: const Color(0xFF006C49),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ReportWastePage()),
        ),
        tooltip: "Lapor Sampah",
        icon: const Icon(Icons.campaign),
        label: const Text("Lapor Sampah"),
        backgroundColor: const Color(0xFF006C49),
        foregroundColor: Colors.white,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      body: _buildCurrentPage(),

      // === Bottom navigation ===
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }
}

// Isi homepage (tab Beranda)
class HomeContent extends StatefulWidget {
  final String username;

  const HomeContent({
    super.key,
    required this.username,
  });

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  // Data hasil fetch API (default sementara menggunakan nama variabel)
  String wasteBankCount = 'wasteBankCount';
  String trashPointCount = 'trashPointCount';
  String myReportsCount = 'myReportsCount';
  String verifiedReportsCount = 'verifiedReportsCount';
  String userPoints = 'userPoints';
  String userTier = 'userTier';

  List<_IncidentReport> _recentReports = [];
  List<_CommunityComment> _comments = [];

  String _selectedMapFilter = 'Semua';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  Future<void> _fetchDashboardData() async {
    // TODO: Ganti dengan pemanggilan API dashboard backend (Django DRF)
    // Contoh:
    // final data = await apiClient.get('/api/dashboard/');
    // setState(() {
    //   wasteBankCount = data['stats']['waste_bank_count'].toString();
    //   trashPointCount = data['stats']['trash_point_count'].toString();
    //   myReportsCount = data['stats']['my_reports_count'].toString();
    //   verifiedReportsCount = data['stats']['verified_reports_count'].toString();
    //   userPoints = data['user']['points'].toString();
    //   userTier = data['user']['tier'];
    //   _recentReports = (data['recent_reports'] as List)
    //       .map((e) => _IncidentReport.fromJson(e))
    //       .toList();
    //   _comments = (data['comments'] as List)
    //       .map((e) => _CommunityComment.fromJson(e))
    //       .toList();
    // });
  }

  void _addComment() {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final initial =
        widget.username.isNotEmpty ? widget.username[0].toUpperCase() : '?';

    setState(() {
      _comments.insert(
        0,
        _CommunityComment(
          initials: initial,
          author: widget.username,
          timeAgo: 'Baru saja',
          message: text,
          avatarBg: const Color(0xFFC3ECD7),
          avatarFg: const Color(0xFF002115),
          isStaff: false,
        ),
      );
      _commentController.clear();
    });
    FocusScope.of(context).unfocus();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Top Welcome Hub
          _buildWelcomeCard(),
          const SizedBox(height: 16),

          // 2. 4 Stat Cards Grid (2x2)
          _buildStatsGrid(),
          const SizedBox(height: 16),

          // 3. Interactive Map & Action Section (Map Placeholder)
          _buildMapSection(),
          const SizedBox(height: 16),

          // 4. Laporan Terbaru (Incident Feed)
          _buildIncidentFeedSection(),
          const SizedBox(height: 16),

          // 5. Diskusi Komunitas
          _buildCommunitySection(),
        ],
      ),
    );
  }

  // ===========================================================================
  // 1. TOP WELCOME HUB
  // ===========================================================================
  Widget _buildWelcomeCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: wasteWhistleBoxDecoration(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            'Selamat Datang, ${widget.username}!',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              letterSpacing: -0.5,
              color: const Color(0xFF131B2E),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. 4 STAT CARDS GRID (2x2)
  // ===========================================================================
  Widget _buildStatsGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'Bank Sampah',
                value: wasteBankCount,
                valueColor: const Color(0xFF131B2E),
                iconBg: const Color(0xFF97F5CC),
                iconColor: const Color(0xFF007353),
                icon: Icons.recycling_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                title: 'Titik Sampah',
                value: trashPointCount,
                valueColor: const Color(0xFFBA1A1A),
                iconBg: const Color(0xFFFFDAD6),
                iconColor: const Color(0xFFBA1A1A),
                icon: Icons.warning_amber_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'Laporan Saya',
                value: myReportsCount,
                valueColor: const Color(0xFF131B2E),
                iconBg: const Color(0xFFC3ECD7),
                iconColor: const Color(0xFF416656),
                icon: Icons.assignment_turned_in_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                title: 'Poin Anda',
                value: userPoints,
                unitSuffix: 'PTS',
                valueColor: const Color(0xFF006C49),
                iconBg: const Color(0xFFE2E7FF),
                iconColor: const Color(0xFF006C49),
                icon: Icons.workspace_premium_rounded,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    String? unitSuffix,
    required Color valueColor,
    required Color iconBg,
    required Color iconColor,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: wasteWhistleBoxDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    letterSpacing: 0.44,
                    color: const Color(0xFF3C4A42),
                  ),
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                      height: 1.0,
                      letterSpacing: -0.56,
                      color: valueColor,
                    ),
                  ),
                ),
              ),
              if (unitSuffix != null) ...[
                const SizedBox(width: 4),
                Text(
                  unitSuffix,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    letterSpacing: 0.24,
                    color: valueColor,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. MAP & FILTER SECTION (PLACEHOLDER FOR MAP)
  // ===========================================================================
  Widget _buildMapSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: wasteWhistleBoxDecoration(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search Bar
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFEAEAEA)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: Color(0xFF6C7A71),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: const Color(0xFF131B2E),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: 'Cari laporan atau patokan jalan...',
                      hintStyle: GoogleFonts.inter(
                        fontSize: 14,
                        color: const Color(0xFF6C7A71),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Filter Chips Row
          SizedBox(
            height: 36,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Text(
                    'FILTER',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                      letterSpacing: 1.4,
                      color: const Color(0xFF6C7A71),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    label: 'Perlu Tindakan',
                    bgColor: const Color(0xFFFFDAD6),
                    dotColor: const Color(0xFFBA1A1A),
                    textColor: const Color(0xFF93000A),
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    label: 'Selesai',
                    bgColor: const Color(0xFF97F5CC),
                    dotColor: const Color(0xFF006C4E),
                    textColor: const Color(0xFF00513A),
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    label: 'Bank Sampah',
                    bgColor: const Color(0xFFDAE2FD),
                    dotColor: const Color(0xFF006C49),
                    textColor: const Color(0xFF131B2E),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Map Placeholder Container
          Container(
            height: 260,
            decoration: BoxDecoration(
              color: const Color(0xFFEAEDFF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFD5DCFA),
                width: 1,
              ),
            ),
            child: Stack(
              children: [
                // Center Placeholder Info
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x14000000),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.map_outlined,
                          size: 26,
                          color: Color(0xFF006C49),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Peta Interaktif (Placeholder)',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: const Color(0xFF131B2E),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Filter aktif: $_selectedMapFilter',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: const Color(0xFF416656),
                        ),
                      ),
                    ],
                  ),
                ),

                // Left Map Controls (+, -, Lokasi Saya)
                Positioned(
                  left: 10,
                  top: 10,
                  child: Column(
                    children: [
                      _buildMapControlButton(Icons.add_rounded, () {}),
                      const SizedBox(height: 6),
                      _buildMapControlButton(Icons.remove_rounded, () {}),
                      const SizedBox(height: 10),
                      _buildMapControlButton(
                        Icons.my_location_rounded,
                        () {},
                        iconColor: const Color(0xFF006C49),
                      ),
                    ],
                  ),
                ),

                // Bottom Action Pill Button
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 12,
                  child: Center(
                    child: Material(
                      color: const Color(0xFF1B3F31),
                      borderRadius: BorderRadius.circular(999),
                      elevation: 3,
                      child: InkWell(
                        onTap: () {
                          // TODO: Open full interactive map screen
                        },
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.map_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Buka Peta Interaktif',
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required Color bgColor,
    required Color dotColor,
    required Color textColor,
  }) {
    final isSelected = _selectedMapFilter == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedMapFilter = isSelected ? 'Semua' : label;
        });
      },
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
          border: isSelected
              ? Border.all(color: dotColor, width: 1.5)
              : Border.all(color: Colors.transparent),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 11,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapControlButton(
    IconData icon,
    VoidCallback onTap, {
    Color iconColor = const Color(0xFF131B2E),
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      elevation: 2,
      shadowColor: Colors.black12,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(icon, size: 16, color: iconColor),
        ),
      ),
    );
  }

  // ===========================================================================
  // 4. LAPORAN TERBARU (INCIDENT FEED - EMPTY UNTIL FETCHED)
  // ===========================================================================
  Widget _buildIncidentFeedSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: wasteWhistleBoxDecoration(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'Laporan Terbaru',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: const Color(0xFF131B2E),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAEDFF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${_recentReports.length} Aktif',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: const Color(0xFF3C4A42),
                      ),
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () {
                  // TODO: Navigate to full reports list
                },
                child: Text(
                  'Semua',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: const Color(0xFF006C49),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_recentReports.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F3FF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.inbox_outlined,
                    size: 28,
                    color: Color(0xFF6C7A71),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Belum ada laporan terbaru',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                      color: const Color(0xFF6C7A71),
                    ),
                  ),
                ],
              ),
            )
          else
            ..._recentReports.map(
              (report) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildFeedItem(report),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFeedItem(_IncidentReport report) {
    final isResolved = report.isResolved;
    final avatarBg =
        isResolved ? const Color(0xFF97F5CC) : const Color(0xFFFFDAD6);
    final avatarFg =
        isResolved ? const Color(0xFF00513A) : const Color(0xFFBA1A1A);
    final statusBg =
        isResolved ? const Color(0xFF97F5CC) : const Color(0xFFFFDAD6);
    final statusFg =
        isResolved ? const Color(0xFF002115) : const Color(0xFFBA1A1A);
    final statusLabel = isResolved ? 'SELESAI' : 'PERLU TINDAKAN';
    final initial =
        report.author.isNotEmpty ? report.author[0].toUpperCase() : '?';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F3FF),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: avatarBg,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        initial,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: avatarFg,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        report.author,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          letterSpacing: 0.24,
                          color: const Color(0xFF131B2E),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      report.timeAgo,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: const Color(0xFF6C7A71),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isResolved)
                      Icon(Icons.check_rounded, size: 11, color: statusFg)
                    else
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusFg,
                          shape: BoxShape.circle,
                        ),
                      ),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                        letterSpacing: 0.25,
                        color: statusFg,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAEDFF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isResolved
                      ? Icons.check_circle_outline_rounded
                      : Icons.delete_sweep_rounded,
                  color: const Color(0xFF416656),
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        height: 1.35,
                        color: const Color(0xFF131B2E),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: Color(0xFF3C4A42),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            report.location,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: const Color(0xFF3C4A42),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 5. DISKUSI KOMUNITAS (EMPTY UNTIL FETCHED / SUBMITTED)
  // ===========================================================================
  Widget _buildCommunitySection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: wasteWhistleBoxDecoration(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF97F5CC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.forum_rounded,
                  size: 18,
                  color: Color(0xFF002115),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Diskusi Komunitas',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: const Color(0xFF131B2E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Koordinasi warga & petugas kebersihan sekitar',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        height: 1.4,
                        color: const Color(0xFF3C4A42),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF97F5CC),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_comments.length} Komentar',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    color: const Color(0xFF002115),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Comment Input Box
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFEAEAEA)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _commentController,
                  minLines: 1,
                  maxLines: 2,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: const Color(0xFF131B2E),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: 'Tulis komentar atau informasi baru...',
                    hintStyle: GoogleFonts.inter(
                      fontSize: 14,
                      color: const Color(0xFF6C7A71),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Material(
                      color: const Color(0xFF006C49),
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        onTap: _addComment,
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 7,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.send_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Kirim Komentar',
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Comments List
          if (_comments.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F3FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  'Belum ada komentar',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                    color: const Color(0xFF6C7A71),
                  ),
                ),
              ),
            )
          else
            ..._comments.map(
              (comment) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F3FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: comment.avatarBg,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              comment.initials,
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                                color: comment.avatarFg,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            comment.author,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                              letterSpacing: 0.24,
                              color: const Color(0xFF131B2E),
                            ),
                          ),
                          if (comment.isStaff) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAEDFF),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'PETUGAS',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                  color: const Color(0xFF006C49),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(width: 6),
                          Text(
                            comment.timeAgo,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: const Color(0xFF6C7A71),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.only(left: 32),
                        child: Text(
                          comment.message,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            height: 1.35,
                            color: const Color(0xFF3C4A42),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  BoxDecoration wasteWhistleBoxDecoration({double radius = 20}) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: const Color(0x0A002115),
        width: 0.8,
      ),
      color: Colors.white,
      boxShadow: const [
        BoxShadow(
          color: Color(0x12002115),
          blurRadius: 12,
          spreadRadius: 1,
          offset: Offset(0, 3),
        ),
      ],
    );
  }
}

class _IncidentReport {
  final String author;
  final String timeAgo;
  final String title;
  final String location;
  final bool isResolved;

  const _IncidentReport({
    required this.author,
    required this.timeAgo,
    required this.title,
    required this.location,
    required this.isResolved,
  });

  factory _IncidentReport.fromJson(Map<String, dynamic> json) {
    return _IncidentReport(
      author: json['author'] ?? 'author',
      timeAgo: json['time_ago'] ?? '',
      title: json['title'] ?? 'title',
      location: json['location'] ?? 'location',
      isResolved: json['is_resolved'] ?? false,
    );
  }
}

class _CommunityComment {
  final String initials;
  final String author;
  final String timeAgo;
  final String message;
  final Color avatarBg;
  final Color avatarFg;
  final bool isStaff;

  const _CommunityComment({
    required this.initials,
    required this.author,
    required this.timeAgo,
    required this.message,
    required this.avatarBg,
    required this.avatarFg,
    required this.isStaff,
  });

  factory _CommunityComment.fromJson(Map<String, dynamic> json) {
    final authorName = json['author'] ?? 'author';
    final isStaff = json['is_staff'] ?? false;
    return _CommunityComment(
      initials: authorName.isNotEmpty ? authorName[0].toUpperCase() : '?',
      author: authorName,
      timeAgo: json['time_ago'] ?? '',
      message: json['message'] ?? '',
      avatarBg:
          isStaff ? const Color(0xFF6FFBBE) : const Color(0xFFC3ECD7),
      avatarFg:
          isStaff ? const Color(0xFF002113) : const Color(0xFF002115),
      isStaff: isStaff,
    );
  }
}
