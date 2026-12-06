import 'dart:convert';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/bottom_navigation.dart';
import 'education.dart';
import 'report_waste.dart';
import 'rewards.dart';
import 'waste_bank.dart';

/// Konfigurasi endpoint API sesuai project-level `urls.py` & app `api_urls.py`.
class ApiConfig {
  // Android Emulator: 'http://10.0.2.2:8000'
  // iOS Simulator / Desktop / Web: 'http://127.0.0.1:8000'
  // Production: 'https://domain-anda.com'
  static const String baseUrl = 'http://10.0.2.2:8000';

  // Prefix dari WasteWhistle/urls.py
  static const String reportsMyEndpoint = '/api/v1/reports/';
  static const String reportsMapEndpoint = '/api/v1/reports/map/';
  static const String commentsEndpoint = '/comment-api/v1/comments/';
  static const String rewardsMeEndpoint = '/reward-api/v1/rewards/me/';
  static const String wasteBanksEndpoint = '/directory-api/v1/wastebanks/';

  // Isi token DRF (dari POST /comment-api/v1/auth/token/ atau /directory-api/v1/auth/token/)
  // serta cookie session/CSRF jika endpoint memakai SessionAuthentication.
  static String? authToken;
  static String? sessionCookie;
  static String? csrfToken;

  static Map<String,String> get headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (authToken != null && authToken!.isNotEmpty)
          'Authorization': 'Token $authToken',
        if (sessionCookie != null && sessionCookie!.isNotEmpty)
          'Cookie': sessionCookie!,
        if (csrfToken != null && csrfToken!.isNotEmpty)
          'X-CSRFToken': csrfToken!,
      };
}

class MyHomePage extends StatefulWidget {
  final String initialUsername;
  final bool isStaff;

  const MyHomePage({
    super.key,
    this.initialUsername = 'username',
    this.isStaff = false,
  });

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _currentIndex = 0;
  late String _username;
  late bool _isStaff;

  final GlobalKey<_HomeContentState> _homeKey = GlobalKey<_HomeContentState>();

  @override
  void initState() {
    super.initState();
    _username = widget.initialUsername;
    _isStaff = widget.isStaff;
  }

  String get _userInitial {
    final trimmed = _username.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed[0].toUpperCase();
  }

  Widget _buildCurrentPage() {
    switch (_currentIndex) {
      case 0:
        return HomeContent(
          key: _homeKey,
          username: _username,
          isStaff: _isStaff,
          onUserProfileDetected: (detectedName, detectedStaff) {
            if (!mounted) return;
            setState(() {
              if (detectedName != null && detectedName.isNotEmpty) {
                _username = detectedName;
              }
              if (detectedStaff != null) {
                _isStaff = detectedStaff;
              }
            });
          },
        );
      case 1:
        return const WasteBankPage();
      case 2:
        return const EducationPage();
      case 3:
        return const RewardsPage();
      default:
        return HomeContent(
          key: _homeKey,
          username: _username,
          isStaff: _isStaff,
        );
    }
  }

  Future<void> _openReportWastePage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ReportWastePage()),
    );
    _homeKey.currentState?.refreshDashboard();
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
        onPressed: _openReportWastePage,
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
  final bool isStaff;
  final void Function(String? username, bool? isStaff)? onUserProfileDetected;

  const HomeContent({
    super.key,
    required this.username,
    this.isStaff = false,
    this.onUserProfileDetected,
  });

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  // Statistik Dashboard (mengikuti 4 kartu statistik pada body.html)
  String wasteBankCount = '0';
  String trashPointCount = '0';
  String myReportsCount = '0';
  String userPoints = '0';

  List<_IncidentReport> _allReports = [];
  Set<String> _myReportIds = {};
  List<_WasteBankItem> _wasteBanks = [];
  List<_CommunityComment> _comments = [];

  bool _isLoading = true;
  bool _isSubmittingComment = false;

  // Independent layer toggle states (matching web version)
  bool _showUnresolved = true;
  bool _showResolved = true;
  bool _showWasteBanks = true;

  String _searchQuery = '';
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();

  static const LatLng _defaultCenter = LatLng(-6.2088, 106.8456);

  String get _timeGreeting {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'Selamat Pagi';
    if (hour >= 11 && hour < 15) return 'Selamat Siang';
    if (hour >= 15 && hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  List<_IncidentReport> get _filteredReports {
    if (_searchQuery.isEmpty) return _allReports;
    return _allReports.where((r) {
      return r.title.toLowerCase().contains(_searchQuery) ||
          r.locationNote.toLowerCase().contains(_searchQuery);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase().trim();
      });
    });
    refreshDashboard();
  }

  Future<void> refreshDashboard() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    await Future.wait([
      _fetchReports(),
      _fetchWasteBanks(),
      _fetchComments(),
      _fetchRewardSummary(),
    ]);

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  // ===========================================================================
  // API CALLS (DJANGO REST FRAMEWORK)
  // ===========================================================================
  Future<void> _fetchReports() async {
    try {
      final responses = await Future.wait([
        http.get(
          Uri.parse('${ApiConfig.baseUrl}${ApiConfig.reportsMapEndpoint}'),
          headers: ApiConfig.headers,
        ),
        http.get(
          Uri.parse('${ApiConfig.baseUrl}${ApiConfig.reportsMyEndpoint}'),
          headers: ApiConfig.headers,
        ),
      ]);

      final mapRes = responses[0];
      final myRes = responses[1];

      final Set<String> ownedIds = {};
      List<_IncidentReport> myParsed = [];
      if (myRes.statusCode == 200) {
        final decodedMy = jsonDecode(myRes.body);
        final rawMyList = _extractList(decodedMy, fallbackKey: 'reports');
        myParsed = rawMyList
            .where((item) => item is Map)
            .map((item) => _IncidentReport.fromJson(item as Map))
            .toList();
        for (final r in myParsed) {
          ownedIds.add(r.id.toString());
        }
      }

      List<_IncidentReport> allParsed = myParsed;
      if (mapRes.statusCode == 200) {
        final decodedMap = jsonDecode(mapRes.body);
        final rawMapList = _extractList(decodedMap, fallbackKey: 'reports');
        allParsed = rawMapList
            .where((item) => item is Map)
            .map((item) => _IncidentReport.fromJson(item as Map))
            .toList();
      }

      if (!mounted) return;
      setState(() {
        _allReports = allParsed;
        _myReportIds = ownedIds;
        trashPointCount = allParsed.length.toString();
        myReportsCount = ownedIds.length.toString();
      });

      _fitMapToReports(allParsed);
    } catch (_) {}
  }

  Future<void> _fetchWasteBanks() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.wasteBanksEndpoint}'),
        headers: ApiConfig.headers,
      );
      if (response.statusCode != 200) return;

      final decoded = jsonDecode(response.body);
      final rawList = _extractList(decoded, fallbackKey: 'wastebanks');
      final parsed = rawList
          .where((item) => item is Map)
          .map((item) => _WasteBankItem.fromJson(item as Map))
          .toList();

      if (!mounted) return;
      setState(() {
        _wasteBanks = parsed;
        wasteBankCount = parsed.length.toString();
      });
    } catch (_) {}
  }

  Future<void> _fetchComments() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.commentsEndpoint}'),
        headers: ApiConfig.headers,
      );
      if (response.statusCode != 200) return;

      final decoded = jsonDecode(response.body);
      final rawList = _extractList(decoded, fallbackKey: 'comments');
      final parsed = rawList
          .where((item) => item is Map)
          .map((item) => _CommunityComment.fromJson(item as Map))
          .toList();

      if (!mounted) return;
      setState(() {
        _comments = parsed;
      });

      // Sinkronkan username & status staff dari komentar user saat ini jika tersedia
      if (parsed.isNotEmpty && widget.username == 'username') {
        final first = parsed.first;
        widget.onUserProfileDetected?.call(first.author, first.isStaff);
      }
    } catch (_) {}
  }

  Future<void> _fetchRewardSummary() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.rewardsMeEndpoint}'),
        headers: ApiConfig.headers,
      );
      if (response.statusCode != 200) return;

      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['total_poin'] != null) {
        if (!mounted) return;
        setState(() {
          userPoints = decoded['total_poin'].toString();
        });
      }
    } catch (_) {}
  }

  List<dynamic> _extractList(dynamic decoded, {required String fallbackKey}) {
    if (decoded is List) return decoded;
    if (decoded is Map) {
      if (decoded[fallbackKey] is List) return decoded[fallbackKey] as List;
      if (decoded['results'] is List) return decoded['results'] as List;
    }
    return const [];
  }

  bool _isOwnedReport(_IncidentReport report) {
    return _myReportIds.contains(report.id.toString());
  }

  String _resolveReporterDisplay(_IncidentReport report) {
    if (report.reporterUsername.isNotEmpty) return report.reporterUsername;
    if (_isOwnedReport(report) && widget.username.isNotEmpty) {
      return widget.username;
    }
    return 'Warga';
  }

  // POST /api/v1/reports/{id}/resolve/
  Future<void> _markReportAsResolved(_IncidentReport report) async {
    final resolveUrl = Uri.parse(
      '${ApiConfig.baseUrl}${ApiConfig.reportsMyEndpoint}${report.id}/resolve/',
    );

    try {
      final response = await http.post(
        resolveUrl,
        headers: ApiConfig.headers,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (!mounted) return;
        setState(() {
          final index = _allReports.indexWhere((r) => r.id == report.id);
          if (index != -1) {
            _allReports[index] = _allReports[index].copyWith(isResolved: true);
          }
        });
        _showSnack('Laporan ditandai selesai.');
      } else {
        _showSnack('Gagal mengubah status laporan.');
      }
    } catch (_) {
      _showSnack('Gagal terhubung ke server.');
    }
  }

  // DELETE /api/v1/reports/{id}/
  Future<void> _confirmAndDeleteReport(_IncidentReport report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Hapus Laporan',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Hapus laporan "${report.title}"? Tindakan ini tidak dapat dibatalkan.',
          style: GoogleFonts.plusJakartaSans(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await http.delete(
        Uri.parse(
          '${ApiConfig.baseUrl}${ApiConfig.reportsMyEndpoint}${report.id}/',
        ),
        headers: ApiConfig.headers,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (!mounted) return;
        setState(() {
          _allReports.removeWhere((r) => r.id == report.id);
          _myReportIds.remove(report.id.toString());
          trashPointCount = _allReports.length.toString();
          myReportsCount = _myReportIds.length.toString();
        });
        _showSnack('Laporan berhasil dihapus.');
      } else {
        _showSnack('Gagal menghapus laporan.');
      }
    } catch (_) {
      _showSnack('Gagal terhubung ke server.');
    }
  }

  // POST /comment-api/v1/comments/
  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _isSubmittingComment) return;

    setState(() => _isSubmittingComment = true);
    FocusScope.of(context).unfocus();

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.commentsEndpoint}'),
        headers: ApiConfig.headers,
        body: jsonEncode({'content': text}),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _CommunityComment newComment;
        if (response.body.isNotEmpty) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map) {
            newComment = _CommunityComment.fromJson(decoded);
          } else {
            newComment = _buildFallbackComment(text);
          }
        } else {
          newComment = _buildFallbackComment(text);
        }

        if (!mounted) return;
        setState(() {
          _comments.insert(0, newComment);
          _commentController.clear();
        });
      } else {
        _showSnack('Gagal mengirim komentar.');
      }
    } catch (_) {
      _showSnack('Gagal terhubung ke server.');
    } finally {
      if (mounted) {
        setState(() => _isSubmittingComment = false);
      }
    }
  }

  _CommunityComment _buildFallbackComment(String text) {
    return _CommunityComment(
      id: DateTime.now().millisecondsSinceEpoch,
      author: widget.username,
      timeAgo: 'Baru saja',
      message: text,
      isStaff: widget.isStaff,
      isEdited: false,
    );
  }

  // PATCH /comment-api/v1/comments/{pk}/
  Future<void> _editComment(_CommunityComment comment) async {
    final editController = TextEditingController(text: comment.message);
    final updatedText = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Edit Komentar',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: editController,
          maxLines: 3,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Tulis perubahan komentar…',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, editController.text.trim()),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF006C49),
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    editController.dispose();

    if (updatedText == null ||
        updatedText.isEmpty ||
        updatedText == comment.message) {
      return;
    }

    try {
      final response = await http.patch(
        Uri.parse(
          '${ApiConfig.baseUrl}${ApiConfig.commentsEndpoint}${comment.id}/',
        ),
        headers: ApiConfig.headers,
        body: jsonEncode({'content': updatedText}),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (!mounted) return;
        setState(() {
          final idx = _comments.indexWhere((c) => c.id == comment.id);
          if (idx != -1) {
            _comments[idx] = _comments[idx].copyWith(
              message: updatedText,
              isEdited: true,
            );
          }
        });
        _showSnack('Komentar diperbarui.');
      } else {
        _showSnack('Gagal mengedit komentar.');
      }
    } catch (_) {
      _showSnack('Gagal terhubung ke server.');
    }
  }

  // DELETE /comment-api/v1/comments/{pk}/
  Future<void> _deleteComment(_CommunityComment comment) async {
    try {
      final response = await http.delete(
        Uri.parse(
          '${ApiConfig.baseUrl}${ApiConfig.commentsEndpoint}${comment.id}/',
        ),
        headers: ApiConfig.headers,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (!mounted) return;
        setState(() {
          _comments.removeWhere((c) => c.id == comment.id);
        });
        _showSnack('Komentar dihapus.');
      } else {
        _showSnack('Gagal menghapus komentar.');
      }
    } catch (_) {
      _showSnack('Gagal terhubung ke server.');
    }
  }

  void _fitMapToReports(List<_IncidentReport> reports) {
    final points = reports
        .where((r) => r.hasValidCoordinates)
        .map((r) => LatLng(r.latitude!, r.longitude!))
        .toList();

    if (points.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        if (points.length == 1) {
          _mapController.move(points.first, 15.0);
        } else {
          _mapController.fitCamera(
            CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(points),
              padding: const EdgeInsets.all(40),
            ),
          );
        }
      } catch (_) {}
    });
  }

  void _focusReportOnMap(_IncidentReport report) {
    if (!report.hasValidCoordinates) return;

    setState(() {
      if (report.isResolved && !_showResolved) {
        _showResolved = true;
      } else if (!report.isResolved && !_showUnresolved) {
        _showUnresolved = true;
      }
    });

    _mapController.move(LatLng(report.latitude!, report.longitude!), 17.0);
    _showReportPopupSheet(report);
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.plusJakartaSans(fontSize: 12)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _commentController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: const Color(0xFF006C49),
      onRefresh: refreshDashboard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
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

            // 3. Interactive Map & Filter Section
            _buildMapSection(),
            const SizedBox(height: 16),

            // 4. Laporan Terbaru (Incident Feed)
            _buildIncidentFeedSection(),
            const SizedBox(height: 16),

            // 5. Diskusi Komunitas
            _buildCommunitySection(),
          ],
        ),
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
            '$_timeGreeting, ${widget.username}!',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              letterSpacing: -0.5,
              color: const Color(0xFF101F19),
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
                title: 'Total Bank Sampah',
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
                title: 'Total Titik Sampah',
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
                title: 'Poin Pengguna',
                value: userPoints,
                unitSuffix: 'pts',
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
  // 3. INTERACTIVE MAP & FILTER SECTION (FLUTTER_MAP)
  // ===========================================================================
  List<Marker> _buildMapMarkers() {
    final markers = <Marker>[];

    // 1. Report Markers (Unresolved = Red, Resolved = Green)
    for (final report in _filteredReports) {
      if (!report.hasValidCoordinates) continue;
      if (report.isResolved && !_showResolved) continue;
      if (!report.isResolved && !_showUnresolved) continue;

      markers.add(
        Marker(
          point: LatLng(report.latitude!, report.longitude!),
          width: 32,
          height: 44,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onTap: () => _showReportPopupSheet(report),
            child: _MapPinIcon(
              type: report.isResolved
                  ? _MapPinType.resolved
                  : _MapPinType.unresolved,
            ),
          ),
        ),
      );
    }

    // 2. Waste Bank Markers (Blue)
    if (_showWasteBanks) {
      for (final bank in _wasteBanks) {
        if (!bank.hasValidCoordinates) continue;
        markers.add(
          Marker(
            point: LatLng(bank.latitude!, bank.longitude!),
            width: 34,
            height: 46,
            alignment: Alignment.topCenter,
            child: GestureDetector(
              onTap: () => _showWasteBankPopupSheet(bank),
              child: const _MapPinIcon(type: _MapPinType.wasteBank),
            ),
          ),
        );
      }
    }

    return markers;
  }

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
              border: Border.all(color: const Color(0xFFE2EDE6)),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: Color(0xFF8CA096),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: const Color(0xFF101F19),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText:
                          'Cari laporan berdasarkan judul atau patokan lokasi…',
                      hintStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: const Color(0xFF8CA096),
                      ),
                    ),
                  ),
                ),
                if (_searchQuery.isNotEmpty)
                  GestureDetector(
                    onTap: () => _searchController.clear(),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Color(0xFF8CA096),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Filter Chips Row (Web version: FILTER + 3 independent toggle chips)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'FILTER',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                  letterSpacing: 1.4,
                  color: const Color(0xFF8CA096),
                ),
              ),
              _buildFilterChip(
                label: 'Belum Selesai',
                dotColor: const Color(0xFFDC2626),
                isSelected: _showUnresolved,
                onTap: () => setState(() => _showUnresolved = !_showUnresolved),
              ),
              _buildFilterChip(
                label: 'Selesai',
                dotColor: const Color(0xFF16A34A),
                isSelected: _showResolved,
                onTap: () => setState(() => _showResolved = !_showResolved),
              ),
              _buildFilterChip(
                label: 'Bank Sampah',
                dotColor: const Color(0xFF2563EB),
                isSelected: _showWasteBanks,
                onTap: () => setState(() => _showWasteBanks = !_showWasteBanks),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Interactive Map Container
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Container(
              height: 340,
              decoration: BoxDecoration(
                color: const Color(0xFFEAEDFF),
                border: Border.all(
                  color: const Color(0xFFE2EDE6),
                  width: 1,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: const MapOptions(
                      initialCenter: _defaultCenter,
                      initialZoom: 13.0,
                      minZoom: 5.0,
                      maxZoom: 20.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.wastewhistle.app',
                      ),
                      MarkerLayer(markers: _buildMapMarkers()),
                    ],
                  ),

                  if (_isLoading)
                    const Positioned(
                      top: 12,
                      right: 12,
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Color(0xFF006C49),
                        ),
                      ),
                    ),

                  // Left Map Controls (+, -, fit bounds)
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildMapControlButton(Icons.add_rounded, () {
                            final nextZoom =
                                (_mapController.camera.zoom + 1).clamp(5.0, 20.0);
                            _mapController.move(
                              _mapController.camera.center,
                              nextZoom,
                            );
                          }),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: Color(0xFFF0F4F2),
                          ),
                          _buildMapControlButton(Icons.remove_rounded, () {
                            final nextZoom =
                                (_mapController.camera.zoom - 1).clamp(5.0, 20.0);
                            _mapController.move(
                              _mapController.camera.center,
                              nextZoom,
                            );
                          }),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: Color(0xFFF0F4F2),
                          ),
                          _buildMapControlButton(
                            Icons.my_location_rounded,
                            () {
                              if (_allReports.any((r) => r.hasValidCoordinates)) {
                                _fitMapToReports(_allReports);
                              } else {
                                _mapController.move(_defaultCenter, 13.0);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom-Center "Laporkan Titik Sampah" Pill Button (Web .btn-dark)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 14,
                    child: Center(
                      child: Material(
                        color: const Color(0xFF15382B),
                        borderRadius: BorderRadius.circular(999),
                        elevation: 3,
                        shadowColor: const Color(0x33101F19),
                        child: InkWell(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ReportWastePage(),
                              ),
                            );
                            refreshDashboard();
                          },
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 12,
                            ),
                            child: Text(
                              'Laporkan Titik Sampah',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                letterSpacing: -0.1,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required Color dotColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFDCF3E4) : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFB6E7C9)
                : const Color(0xFFE2EDE6),
            width: 1,
          ),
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
            const SizedBox(width: 7),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: const Color(0xFF101F19),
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
    Color iconColor = const Color(0xFF101F19),
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 34,
        height: 34,
        child: Icon(icon, size: 16, color: iconColor),
      ),
    );
  }

  // ===========================================================================
  // MAP MARKER POPUP BOTTOM SHEETS (MATCHING LEAFLET POPUPS IN HTML)
  // ===========================================================================
  void _showReportPopupSheet(_IncidentReport report) {
    final canManage = widget.isStaff || _isOwnedReport(report);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2EDE6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: report.isResolved
                            ? const Color(0xFFDCF3E4)
                            : const Color(0xFFFDE8E8),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        report.isResolved ? 'SELESAI' : 'BELUM SELESAI',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: report.isResolved
                              ? const Color(0xFF0E8A47)
                              : const Color(0xFFDC3D43),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (report.formattedDate.isNotEmpty)
                      Text(
                        '📅 ${report.formattedDate}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: const Color(0xFF64766D),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  report.title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF11352B),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  report.description.isNotEmpty
                      ? report.description
                      : 'Tidak ada deskripsi.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    height: 1.4,
                    color: const Color(0xFF1A202C),
                  ),
                ),
                if (report.locationNote.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    '📍 Patokan: ${report.locationNote}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: const Color(0xFF64766D),
                    ),
                  ),
                ],
                if (report.hasValidCoordinates) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: Color(0xFFE2EDE6)),
                  const SizedBox(height: 8),
                  Text(
                    'Koordinat: ${report.latitude!.toStringAsFixed(5)}, ${report.longitude!.toStringAsFixed(5)}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF115D3F),
                    ),
                  ),
                ],
                if (!report.isResolved && canManage) ...[
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _markReportAsResolved(report);
                    },
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Tandai Selesai'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDCF3E4),
                      foregroundColor: const Color(0xFF0C4A35),
                      elevation: 0,
                      shape: const StadiumBorder(),
                      textStyle: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
                if (canManage) ...[
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _confirmAndDeleteReport(report);
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 16),
                    label: const Text('Hapus Laporan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFDECEC),
                      foregroundColor: const Color(0xFFDC2626),
                      elevation: 0,
                      shape: const StadiumBorder(),
                      textStyle: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showWasteBankPopupSheet(_WasteBankItem bank) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2EDE6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F0FE),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'BANK SAMPAH',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1D4ED8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  bank.name,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF10251D),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '📍 ${bank.address.isNotEmpty ? bank.address : '-'}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    color: const Color(0xFF6D8076),
                  ),
                ),
                if (bank.contactNumber.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '📞 ${bank.contactNumber}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: const Color(0xFF6D8076),
                    ),
                  ),
                ],
                if (bank.email.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '✉️ ${bank.email}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: const Color(0xFF6D8076),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // ===========================================================================
  // 4. LAPORAN TERBARU (INCIDENT FEED)
  // ===========================================================================
  Widget _buildIncidentFeedSection() {
    final reports = _filteredReports;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: wasteWhistleBoxDecoration(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Laporan Terbaru',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                  letterSpacing: -0.2,
                  color: const Color(0xFF101F19),
                ),
              ),
              Text(
                '${reports.length} laporan',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w600,
                  fontSize: 11.5,
                  color: const Color(0xFF8CA096),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (reports.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FBF9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFC4E8D3),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Text(
                  'Belum ada catatan sekarang.',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                    color: const Color(0xFF8CA096),
                  ),
                ),
              ),
            )
          else
            ...reports.map(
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
    final canManage = widget.isStaff || _isOwnedReport(report);
    final reporterLabel = _resolveReporterDisplay(report);
    final initial =
        reporterLabel.isNotEmpty ? reporterLabel[0].toUpperCase() : '?';

    return InkWell(
      onTap: () => _focusReportOnMap(report),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FBF9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2EDE6)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFDCF3E4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.location_on_outlined,
                size: 20,
                color: Color(0xFF0C4A35),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 10,
                        backgroundColor: const Color(0xFFC3ECD7),
                        child: Text(
                          initial,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0C4A35),
                          ),
                        ),
                      ),
                      Text(
                        reporterLabel,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF12241D),
                        ),
                      ),
                      if (report.timeAgo.isNotEmpty)
                        Text(
                          '· ${report.timeAgo}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF8CA096),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isResolved
                              ? const Color(0xFFDCF3E4)
                              : const Color(0xFFFDE8E8),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isResolved ? 'Selesai' : 'Belum Selesai',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isResolved
                                ? const Color(0xFF0E8A47)
                                : const Color(0xFFDC3D43),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    report.title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF16241F),
                    ),
                  ),
                  if (report.locationNote.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 12,
                          color: Color(0xFF64766D),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            report.locationNote,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              color: const Color(0xFF64766D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (canManage) ...[
              const SizedBox(width: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isResolved)
                    IconButton(
                      onPressed: () => _markReportAsResolved(report),
                      tooltip: 'Tandai Selesai',
                      icon: const Icon(Icons.check_rounded, size: 17),
                      color: const Color(0xFF0C4A35),
                      visualDensity: VisualDensity.compact,
                    ),
                  IconButton(
                    onPressed: () => _confirmAndDeleteReport(report),
                    tooltip: 'Hapus laporan',
                    icon: const Icon(Icons.delete_outline_rounded, size: 17),
                    color: const Color(0xFFE5484D),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 5. DISKUSI KOMUNITAS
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
                  color: const Color(0xFFDCF3E4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 18,
                  color: Color(0xFF0C4A35),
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
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        letterSpacing: -0.3,
                        color: const Color(0xFF101F19),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Suarakan pendapat, saran, atau informasi seputar kebersihan lingkungan.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        height: 1.4,
                        color: const Color(0xFF64766D),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCF3E4),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_comments.length} Komentar',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    color: const Color(0xFF0C4A35),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Comment Input Box ("Tulis Komentar Baru")
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FBF9),
              border: Border.all(color: const Color(0xFFE2EDE6)),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Tulis Komentar Baru',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: const Color(0xFF101F19),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2EDE6)),
                  ),
                  child: TextField(
                    controller: _commentController,
                    minLines: 2,
                    maxLines: 3,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: const Color(0xFF101F19),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText:
                          'Tulis tanggapan atau catatan lokasi kamu di sini…',
                      hintStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: const Color(0xFF8CA096),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: Material(
                    color: const Color(0xFF006C49),
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      onTap: _isSubmittingComment ? null : _addComment,
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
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
                              _isSubmittingComment
                                  ? 'Mengirim…'
                                  : 'Kirim Komentar',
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
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Comments List
          if (_comments.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FBF9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFC4E8D3),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Text(
                  'Belum ada komentar. Jadi yang pertama berdiskusi!',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: const Color(0xFF8CA096),
                  ),
                ),
              ),
            )
          else
            ..._comments.map((comment) {
              final isOwner = comment.author.toLowerCase() ==
                  widget.username.toLowerCase();
              final canDeleteComment = isOwner || widget.isStaff;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FBF9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2EDE6)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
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
                          comment.initials,
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  comment.author,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: const Color(0xFF101F19),
                                  ),
                                ),
                                if (comment.isStaff)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE7F0FE),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'STAFF',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 9,
                                        letterSpacing: 0.5,
                                        color: const Color(0xFF1D4ED8),
                                      ),
                                    ),
                                  ),
                                if (comment.timeAgo.isNotEmpty)
                                  Text(
                                    '· ${comment.timeAgo}',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF8CA096),
                                    ),
                                  ),
                                if (comment.isEdited)
                                  Text(
                                    '(diedit)',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      fontStyle: FontStyle.italic,
                                      color: const Color(0xFF8CA096),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              comment.message,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                height: 1.45,
                                color: const Color(0xFF2A3B33),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (canDeleteComment)
                        PopupMenuButton<String>(
                          icon: const Icon(
                            Icons.more_vert_rounded,
                            size: 18,
                            color: Color(0xFF8CA096),
                          ),
                          onSelected: (value) {
                            if (value == 'edit') {
                              _editComment(comment);
                            } else if (value == 'delete') {
                              _deleteComment(comment);
                            }
                          },
                          itemBuilder: (_) => [
                            if (isOwner)
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit Komentar'),
                              ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                'Hapus Komentar',
                                style: TextStyle(color: Color(0xFFE5484D)),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            }),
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

// =============================================================================
// CUSTOM MAP PIN WIDGETS (RED / GREEN / BLUE MARKERS SEPERTI LEAFLET DIVICON)
// =============================================================================
enum _MapPinType { unresolved, resolved, wasteBank }

class _MapPinIcon extends StatelessWidget {
  final _MapPinType type;

  const _MapPinIcon({required this.type});

  @override
  Widget build(BuildContext context) {
    final Color pinColor;
    final IconData? innerIcon;

    switch (type) {
      case _MapPinType.unresolved:
        pinColor = const Color(0xFFDC2626);
        innerIcon = null;
        break;
      case _MapPinType.resolved:
        pinColor = const Color(0xFF16A34A);
        innerIcon = Icons.check_rounded;
        break;
      case _MapPinType.wasteBank:
        pinColor = const Color(0xFF2563EB);
        innerIcon = Icons.account_balance_rounded;
        break;
    }

    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Icon(
          Icons.location_on_rounded,
          size: 42,
          color: pinColor,
          shadows: const [
            Shadow(
              color: Color(0x40000000),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        Positioned(
          top: 9,
          child: Container(
            width: 14,
            height: 14,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: innerIcon != null
                ? Icon(innerIcon, size: 10, color: pinColor)
                : null,
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// DATA MODELS & JSON PARSERS (SESUAI DRF SERIALIZERS)
// =============================================================================
class _IncidentReport {
  final dynamic id;
  final String reporterUsername;
  final String title;
  final String description;
  final String locationNote;
  final double? latitude;
  final double? longitude;
  final bool isResolved;
  final String timeAgo;
  final String formattedDate;

  const _IncidentReport({
    required this.id,
    required this.reporterUsername,
    required this.title,
    required this.description,
    required this.locationNote,
    this.latitude,
    this.longitude,
    required this.isResolved,
    required this.timeAgo,
    required this.formattedDate,
  });

  bool get hasValidCoordinates => latitude != null && longitude != null;

  _IncidentReport copyWith({bool? isResolved}) {
    return _IncidentReport(
      id: id,
      reporterUsername: reporterUsername,
      title: title,
      description: description,
      locationNote: locationNote,
      latitude: latitude,
      longitude: longitude,
      isResolved: isResolved ?? this.isResolved,
      timeAgo: timeAgo,
      formattedDate: formattedDate,
    );
  }

  factory _IncidentReport.fromJson(Map json) {
    final fields = json['fields'] is Map ? json['fields'] as Map : json;

    final createdRaw =
        (fields['created_at'] ?? json['created_at'])?.toString();
    final createdDt =
        createdRaw != null ? DateTime.tryParse(createdRaw)?.toLocal() : null;

    return _IncidentReport(
      id: json['id'] ?? json['pk'] ?? fields['id'],
      reporterUsername:
          (fields['reporter_username'] ?? json['reporter_username'] ?? '')
              .toString(),
      title: (fields['title'] ?? json['title'] ?? 'Laporan Sampah').toString(),
      description:
          (fields['description'] ?? json['description'] ?? '').toString(),
      locationNote:
          (fields['location_note'] ?? json['location_note'] ?? '').toString(),
      latitude:
          double.tryParse((fields['latitude'] ?? json['latitude']).toString()),
      longitude: double.tryParse(
        (fields['longitude'] ?? json['longitude']).toString(),
      ),
      isResolved: (fields['is_resolved'] ?? json['is_resolved']) == true,
      timeAgo: _formatRelativeTime(createdDt),
      formattedDate: _formatShortDate(createdDt),
    );
  }
}

class _WasteBankItem {
  final dynamic id;
  final String name;
  final String address;
  final String contactNumber;
  final String email;
  final double? latitude;
  final double? longitude;

  const _WasteBankItem({
    required this.id,
    required this.name,
    required this.address,
    required this.contactNumber,
    required this.email,
    this.latitude,
    this.longitude,
  });

  bool get hasValidCoordinates => latitude != null && longitude != null;

  factory _WasteBankItem.fromJson(Map json) {
    final fields = json['fields'] is Map ? json['fields'] as Map : json;

    return _WasteBankItem(
      id: json['id'] ?? json['pk'] ?? fields['id'],
      name: (fields['name'] ?? json['name'] ?? 'Bank Sampah').toString(),
      address: (fields['address'] ?? json['address'] ?? '').toString(),
      contactNumber:
          (fields['contact_number'] ?? json['contact_number'] ?? '').toString(),
      email: (fields['email'] ?? json['email'] ?? '').toString(),
      latitude:
          double.tryParse((fields['latitude'] ?? json['latitude']).toString()),
      longitude: double.tryParse(
        (fields['longitude'] ?? json['longitude']).toString(),
      ),
    );
  }
}

class _CommunityComment {
  final dynamic id;
  final String author;
  final String timeAgo;
  final String message;
  final bool isStaff;
  final bool isEdited;

  const _CommunityComment({
    required this.id,
    required this.author,
    required this.timeAgo,
    required this.message,
    required this.isStaff,
    required this.isEdited,
  });

  String get initials => author.isNotEmpty ? author[0].toUpperCase() : 'U';

  _CommunityComment copyWith({String? message, bool? isEdited}) {
    return _CommunityComment(
      id: id,
      author: author,
      timeAgo: timeAgo,
      message: message ?? this.message,
      isStaff: isStaff,
      isEdited: isEdited ?? this.isEdited,
    );
  }

  factory _CommunityComment.fromJson(Map json) {
    final createdRaw = json['created_at']?.toString();
    final createdDt =
        createdRaw != null ? DateTime.tryParse(createdRaw)?.toLocal() : null;

    return _CommunityComment(
      id: json['id'] ?? json['pk'],
      author: (json['username'] ?? json['author'] ?? 'Pengguna').toString(),
      timeAgo: json['time_ago']?.toString() ?? _formatRelativeTime(createdDt),
      message: (json['content'] ?? json['message'] ?? '').toString(),
      isStaff: json['is_staff'] == true || json['is_superuser'] == true,
      isEdited: json['is_edited'] == true,
    );
  }
}

String _formatRelativeTime(DateTime? dt) {
  if (dt == null) return '';
  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds < 60) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 30) return '${diff.inDays} hari lalu';
  return _formatShortDate(dt);
}

String _formatShortDate(DateTime? dt) {
  if (dt == null) return '';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}
