import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/waste_bank.dart';
import '../models/waste_report.dart';
import '../services/auth_state.dart';
import '../services/directory_api_client.dart';
import '../services/report_api_client.dart';
import '../services/rewards_api.dart' show RewardsApi;
import '../widgets/bottom_navigation.dart';

import '../widgets/dashboard/comment_section.dart';
import '../widgets/dashboard/map_section.dart';
import '../widgets/dashboard/stat_card.dart';
import '../widgets/dashboard/report_list_section.dart';

import '../widgets/rewards/rewards_style.dart';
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
  bool _initialized = false;
  String? _lastAuthToken;

  final GlobalKey<CommentSectionState> _commentSectionKey =
      GlobalKey<CommentSectionState>();
  final GlobalKey<WasteMapSectionState> _mapSectionKey =
      GlobalKey<WasteMapSectionState>();

  final ApiClient _directoryApi = ApiClient();
  final RewardsApi _rewardsApi = RewardsApi();

  List<WasteReport> _allReports = [];
  List<WasteReport> _myReports = [];
  List<WasteBank> _wasteBanks = [];
  int _userPoints = 0;
  bool _loadingMapData = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.read<AuthState>().token;
    if (!_initialized || token != _lastAuthToken) {
      _initialized = true;
      _lastAuthToken = token;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadDashboardMapData();
      });
    }
  }

  Future<void> _loadDashboardMapData() async {
    final auth = context.read<AuthState>();
    final reportApi = ReportApiClient.shared;

    if (auth.token != null) {
      reportApi.useSession(token: auth.token!, canModerate: auth.isStaff);
    } else {
      reportApi.signOut();
    }

    setState(() => _loadingMapData = true);

    final allReportsFuture = reportApi
        .getReports(shared: true)
        .catchError((_) => <WasteReport>[]);
    final myReportsFuture = reportApi.signedIn
        ? reportApi.getReports(shared: false).catchError((_) => <WasteReport>[])
        : Future.value(<WasteReport>[]);
    final banksFuture = _directoryApi.getWasteBanks().catchError(
      (_) => <WasteBank>[],
    );
    final pointsFuture = auth.token == null
        ? Future<int>.value(0)
        : _rewardsApi
              .getMyRewards(token: auth.token)
              .then((summary) => summary.totalPoin)
              .catchError((_) => 0);

    final results = await Future.wait([
      allReportsFuture,
      myReportsFuture,
      banksFuture,
      pointsFuture,
    ]);

    if (!mounted) return;
    setState(() {
      _allReports = results[0] as List<WasteReport>;
      _myReports = results[1] as List<WasteReport>;
      _wasteBanks = results[2] as List<WasteBank>;
      _userPoints = results[3] as int;
      _loadingMapData = false;
    });
  }

  Future<void> _handleResolveReport(WasteReport report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Tandai selesai?',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 17,
            color: const Color(0xFF101F19),
          ),
        ),
        content: Text(
          'Tandai "${report.title}" selesai?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: const Color(0xFF2A3B33),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Batal',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF64766D),
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF006C49),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Selesai',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    try {
      await ReportApiClient.shared.resolveReport(report.id);
      await _loadDashboardMapData();
    } on ReportApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _handleDeleteReport(WasteReport report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Hapus laporan?',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 17,
            color: const Color(0xFF101F19),
          ),
        ),
        content: Text(
          'Hapus "${report.title}"? Tindakan ini tidak dapat dibatalkan.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: const Color(0xFF2A3B33),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Batal',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF64766D),
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Hapus',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    try {
      await ReportApiClient.shared.deleteReport(report.id);
      await _loadDashboardMapData();
    } on ReportApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _handleRefresh() async {
    await Future.wait([
      _commentSectionKey.currentState?.refreshComments() ?? Future.value(),
      _loadDashboardMapData(),
    ]);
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
    final myReportIds = _myReports.map((r) => r.id).toSet();

    return RefreshIndicator(
      color: Theme.of(context).colorScheme.primary,
      onRefresh: _handleRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;

          final mapWidget = WasteMapSection(
            key: _mapSectionKey,
            reports: _allReports,
            wasteBanks: _wasteBanks,
            myReportIds: myReportIds,
            isStaff: isStaff,
            isLoading: _loadingMapData,
            onReportCreated: _loadDashboardMapData,
            onResolveReport: _handleResolveReport,
            onDeleteReport: _handleDeleteReport,
          );

          final reportListWidget = ReportListSection(
            reports: _allReports,
            myReportIds: myReportIds,
            isStaff: isStaff,
            isLoading: _loadingMapData,
            maxListHeight: isWide ? 470 : 360,
            onResolveReport: _handleResolveReport,
            onDeleteReport: _handleDeleteReport,
          );

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(25, 25, 25, 70),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2EDE6), width: 1),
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
              DashboardStatCard(
                wasteBankCount: _wasteBanks.length.toString(),
                trashPointCount: _allReports.length.toString(),
                myReportsCount: _myReports.length.toString(),
                userPoints: formatPoints(_userPoints),
              ),
              const SizedBox(height: 16),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: mapWidget),
                    const SizedBox(width: 16),
                    Expanded(flex: 5, child: reportListWidget),
                  ],
                )
              else ...[
                mapWidget,
                const SizedBox(height: 16),
                reportListWidget,
              ],
              const SizedBox(height: 20),
              CommentSection(
                key: _commentSectionKey,
                username: activeUsername,
                isStaff: isStaff,
              ),
            ],
          );
        },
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
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          if (isLoggedIn) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Semantics(
                label: 'Profil $activeUsername',
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF34C486), Color(0xFF0E7A52)],
                    ),
                  ),
                  child: Text(
                    activeUsername.isNotEmpty
                        ? activeUsername[0].toUpperCase()
                        : 'U',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: IconButton(
                tooltip: 'Keluar',
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  await context.read<AuthState>().logout();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Berhasil keluar.')),
                  );
                },
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: IconButton(
                tooltip: 'Masuk',
                icon: const Icon(Icons.login),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
              ),
            ),
        ],
        backgroundColor: Theme.of(context).colorScheme.secondary,
        foregroundColor: Colors.black,
      ),
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _currentIndex,
        onTap: (index) {
          final wasHome = _currentIndex == 0;
          setState(() => _currentIndex = index);
          if (index == 0 && !wasHome) {
            _loadDashboardMapData();
          }
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final tab = await Navigator.push<int>(
            context,
            MaterialPageRoute(
              builder: (_) => ReportWastePage(tabIndex: _currentIndex),
            ),
          );
          if (!mounted) return;
          if (tab != null) setState(() => _currentIndex = tab);
          await _loadDashboardMapData();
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
