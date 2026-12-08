import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/reward.dart';
import '../models/reward_summary.dart';
import '../services/auth_state.dart';
import '../services/rewards_api.dart';
import '../widgets/rewards/catalog_controls.dart';
import '../widgets/rewards/catalog_states.dart';
import '../widgets/rewards/more_points_card.dart';
import '../widgets/rewards/points_card.dart';
import '../widgets/rewards/reward_card.dart';
import '../widgets/rewards/rewards_hero.dart';
import '../widgets/rewards/rewards_style.dart';
import '../widgets/rewards/voucher_section.dart';
import 'rewards/reward_form.dart';

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key, this.api});

  final RewardsApi? api;

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  late final RewardsApi _api;
  final GlobalKey _voucherSectionKey = GlobalKey();
  final TextEditingController _maxPointsController = TextEditingController();
  final Set<String> _redeemingIds = <String>{};

  late Future<List<Reward>> _rewardsFuture;
  late Future<RewardSummary> _summaryFuture;

  String _selectedCategory = '';
  int? _maxPoints;
  String? _token;
  String? _lastAuthToken;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? RewardsApi();
    _rewardsFuture = _api.getRewards();
    _summaryFuture = _api.getMyRewards();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthState>().token;
    if (token == _lastAuthToken) {
      return;
    }
    _lastAuthToken = token;
    _token = token;
    setState(() {
      _rewardsFuture = _api.getRewards(
        kategori: _selectedCategory,
        maksPoin: _maxPoints,
        token: token,
      );
      _summaryFuture = _api.getMyRewards(token: token);
    });
  }

  @override
  void dispose() {
    _maxPointsController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final rewardsFuture = _api.getRewards(
      kategori: _selectedCategory,
      maksPoin: _maxPoints,
      token: _token,
    );
    final summaryFuture = _api.getMyRewards(token: _token);

    if (!mounted) {
      return;
    }
    setState(() {
      _rewardsFuture = rewardsFuture;
      _summaryFuture = summaryFuture;
    });

    try {
      await Future.wait<Object?>([rewardsFuture, summaryFuture]);
    } catch (_) {
      return;
    }
  }

  void _reloadRewards() {
    setState(() {
      _rewardsFuture = _api.getRewards(
        kategori: _selectedCategory,
        maksPoin: _maxPoints,
        token: _token,
      );
    });
  }

  void _reloadSummary() {
    setState(() {
      _summaryFuture = _api.getMyRewards(token: _token);
    });
  }

  void _selectCategory(String kategori) {
    if (_selectedCategory == kategori) {
      return;
    }
    setState(() {
      _selectedCategory = kategori;
      _rewardsFuture = _api.getRewards(
        kategori: kategori,
        maksPoin: _maxPoints,
        token: _token,
      );
    });
  }

  void _applyMaxPoints() {
    final parsed = int.tryParse(_maxPointsController.text.trim());
    final normalized = parsed != null && parsed > 0 ? parsed : null;
    if (normalized == _maxPoints) {
      return;
    }
    setState(() {
      _maxPoints = normalized;
      _rewardsFuture = _api.getRewards(
        kategori: _selectedCategory,
        maksPoin: normalized,
        token: _token,
      );
    });
  }

  void _resetFilters() {
    _maxPointsController.clear();
    setState(() {
      _selectedCategory = '';
      _maxPoints = null;
      _rewardsFuture = _api.getRewards(token: _token);
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  void _scrollToVouchers() {
    final voucherContext = _voucherSectionKey.currentContext;
    if (voucherContext == null) {
      return;
    }
    Scrollable.ensureVisible(
      voucherContext,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      alignment: 0.05,
    );
  }

  Future<void> _redeem(Reward reward) async {
    if (_redeemingIds.contains(reward.id)) {
      return;
    }
    if (_token == null) {
      _showMessage('Silakan login terlebih dahulu untuk menukar hadiah.');
      return;
    }

    final shouldRedeem = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Tukar hadiah?'),
          content: Text(
            'Tukar "${reward.nama}" dengan ${formatPoints(reward.hargaPoin)} Eco-Points?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: RewardsColors.green700,
              ),
              child: const Text('Tukar'),
            ),
          ],
        );
      },
    );

    if (shouldRedeem != true || !mounted) {
      return;
    }

    setState(() {
      _redeemingIds.add(reward.id);
    });

    try {
      final message = await _api.redeemReward(reward.id, token: _token);
      if (!mounted) {
        return;
      }
      await _refresh();
      if (!mounted) {
        return;
      }
      _showMessage(message);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage('Tidak dapat terhubung ke server. Silakan coba lagi.');
    } finally {
      if (mounted) {
        setState(() {
          _redeemingIds.remove(reward.id);
        });
      }
    }
  }

  Future<void> _openRewardForm({Reward? reward}) async {
    if (!context.read<AuthState>().isStaff) {
      _showMessage('Silakan login sebagai petugas untuk mengelola hadiah.');
      return;
    }

    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RewardFormPage(api: _api, reward: reward),
      ),
    );
    if (saved != true || !mounted) {
      return;
    }
    _reloadRewards();
    _showMessage(
      reward == null
          ? 'Hadiah berhasil ditambahkan.'
          : 'Hadiah berhasil diubah.',
    );
  }

  Future<void> _deleteReward(Reward reward) async {
    final token = _token;
    if (token == null || !context.read<AuthState>().isStaff) {
      _showMessage('Silakan login sebagai petugas untuk menghapus hadiah.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Hapus hadiah?'),
          content: Text('Hadiah "${reward.nama}" akan dihapus permanen.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: RewardsColors.danger,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }

    try {
      await _api.deleteReward(reward.id, token: token);
      if (!mounted) {
        return;
      }
      _reloadRewards();
      _showMessage('Hadiah "${reward.nama}" berhasil dihapus.');
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message);
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Tidak dapat terhubung ke server. Silakan coba lagi.');
      }
    }
  }

  Future<void> _useVoucher(RewardRedemption voucher) async {
    final code = voucher.kode.trim();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Voucher Saya',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                voucher.nama,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: RewardsColors.ink,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: RewardsColors.mintSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: RewardsColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kode voucher',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: RewardsColors.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      code.isEmpty ? '-' : code,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: RewardsColors.green900,
                      ),
                    ),
                  ],
                ),
              ),
              if (voucher.tanggal.isNotEmpty) ...[
                const SizedBox(height: 9),
                Text(
                  'Ditukar pada ${voucher.tanggal}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: RewardsColors.muted,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
            FilledButton(
              onPressed: code.isEmpty
                  ? null
                  : () async {
                      await Clipboard.setData(ClipboardData(text: code));
                      if (!dialogContext.mounted) {
                        return;
                      }
                      Navigator.pop(dialogContext);
                      if (!mounted) {
                        return;
                      }
                      _showMessage('Kode voucher disalin.');
                    },
              style: FilledButton.styleFrom(
                backgroundColor: RewardsColors.green700,
              ),
              child: const Text('Salin kode'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isStaff = context.watch<AuthState>().isStaff;

    return ColoredBox(
      color: RewardsColors.background,
      child: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: RewardsColors.green700,
          backgroundColor: Colors.white,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RewardsQuickActions(
                  summaryFuture: _summaryFuture,
                  onVoucherTap: _scrollToVouchers,
                ),
                const SizedBox(height: 10),
                const RewardsHero(),
                if (isStaff) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _openRewardForm(),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Tambah Hadiah'),
                      style: FilledButton.styleFrom(
                        backgroundColor: RewardsColors.green700,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FutureBuilder<RewardSummary>(
                  future: _summaryFuture,
                  builder: (context, snapshot) {
                    return PointsCard(
                      summary: snapshot.data,
                      loading:
                          snapshot.connectionState == ConnectionState.waiting,
                      hasError: snapshot.hasError,
                      onRetry: _reloadSummary,
                    );
                  },
                ),
                const SizedBox(height: 16),
                FutureBuilder<List<Reward>>(
                  future: _rewardsFuture,
                  builder: (context, snapshot) {
                    final rewards = snapshot.data ?? const <Reward>[];

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        RewardsCategoryChips(
                          selected: _selectedCategory,
                          onSelected: _selectCategory,
                        ),
                        const SizedBox(height: 10),
                        RewardsMaxPointsFilter(
                          controller: _maxPointsController,
                          onApply: _applyMaxPoints,
                        ),
                        const SizedBox(height: 12),
                        _buildCatalog(snapshot, rewards, isStaff),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                FutureBuilder<RewardSummary>(
                  future: _summaryFuture,
                  builder: (context, snapshot) {
                    return VoucherSection(
                      key: _voucherSectionKey,
                      summary: snapshot.data,
                      loading:
                          snapshot.connectionState == ConnectionState.waiting,
                      hasError: snapshot.hasError,
                      onRetry: _reloadSummary,
                      onUse: _useVoucher,
                    );
                  },
                ),
                const SizedBox(height: 12),
                MorePointsCard(
                  onTap: () => _showMessage(
                    'Misi dan manfaat tambahan akan segera hadir.',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCatalog(
    AsyncSnapshot<List<Reward>> snapshot,
    List<Reward> rewards,
    bool canManage,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const RewardsCatalogLoading();
    }

    if (snapshot.hasError) {
      return RewardsCatalogMessage(
        icon: Icons.cloud_off_outlined,
        title: 'Gagal memuat hadiah',
        description: 'Periksa koneksi ke server WasteWhistle lalu coba lagi.',
        actionLabel: 'Coba lagi',
        onAction: _reloadRewards,
      );
    }

    if (rewards.isEmpty) {
      final hasFilter = _selectedCategory.isNotEmpty || _maxPoints != null;
      return RewardsCatalogMessage(
        icon: Icons.search_off_outlined,
        title: 'Belum ada hadiah',
        description: hasFilter
            ? 'Tidak ada hadiah yang cocok dengan filtermu.'
            : 'Belum ada hadiah yang tersedia saat ini.',
        actionLabel: hasFilter ? 'Reset filter' : 'Muat ulang',
        onAction: hasFilter ? _resetFilters : _reloadRewards,
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: rewards.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 300,
      ),
      itemBuilder: (context, index) {
        final reward = rewards[index];
        return RewardCard(
          reward: reward,
          redeeming: _redeemingIds.contains(reward.id),
          onRedeem: () => _redeem(reward),
          canManage: canManage,
          onEdit: () => _openRewardForm(reward: reward),
          onDelete: () => _deleteReward(reward),
        );
      },
    );
  }
}
