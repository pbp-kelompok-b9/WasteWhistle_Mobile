import 'package:material_ui/material_ui.dart';

import '../../models/reward.dart';
import 'reward_image.dart';
import 'rewards_style.dart';

class RewardCard extends StatelessWidget {
  const RewardCard({
    super.key,
    required this.reward,
    required this.redeeming,
    required this.onRedeem,
    this.canManage = false,
    this.onEdit,
    this.onDelete,
  });

  final Reward reward;
  final bool redeeming;
  final VoidCallback onRedeem;
  final bool canManage;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  bool get _available => !reward.terkunci && reward.stok > 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RewardsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildImageArea(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildImageArea() {
    final imageUrl = rewardImageUrl(reward.gambar);
    final hasPhoto = imageUrl.isNotEmpty;

    return SizedBox(
      height: 110,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasPhoto)
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              loadingBuilder: (context, child, progress) {
                if (progress == null) {
                  return child;
                }
                return _fallbackImage(showProgress: true);
              },
              errorBuilder: (context, error, stackTrace) => _fallbackImage(),
            )
          else
            _fallbackImage(),
          if (reward.terkunci)
            const Positioned.fill(child: ColoredBox(color: Color(0x33000000))),
          Positioned(top: 8, right: 8, child: _buildImageBadge()),
          if (canManage) Positioned(top: 6, left: 6, child: _buildManageMenu()),
        ],
      ),
    );
  }

  Widget _buildManageMenu() {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: PopupMenuButton<String>(
        tooltip: 'Kelola hadiah',
        padding: EdgeInsets.zero,
        icon: const Icon(
          Icons.more_horiz,
          size: 19,
          color: RewardsColors.green900,
        ),
        onSelected: (value) {
          if (value == 'edit') {
            onEdit?.call();
          } else if (value == 'delete') {
            onDelete?.call();
          }
        },
        itemBuilder: (context) => const [
          PopupMenuItem(
            value: 'edit',
            child: Row(
              children: [
                Icon(Icons.edit_outlined, size: 18),
                SizedBox(width: 8),
                Text('Edit'),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: RewardsColors.danger,
                ),
                SizedBox(width: 8),
                Text('Hapus', style: TextStyle(color: RewardsColors.danger)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackImage({bool showProgress = false}) {
    final locked = reward.terkunci;
    return ColoredBox(
      color: locked ? const Color(0xFFF1F5F2) : RewardsColors.mint,
      child: Center(
        child: showProgress
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: RewardsColors.green700,
                ),
              )
            : Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: RewardsColors.green900.withValues(alpha: 0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  locked
                      ? Icons.lock_outline
                      : rewardCategoryIcon(reward.kategori),
                  size: 24,
                  color: locked ? RewardsColors.muted : RewardsColors.green700,
                ),
              ),
      ),
    );
  }

  Widget _buildImageBadge() {
    late final String label;
    late final Color background;
    late final Color foreground;
    Color? borderColor;

    if (reward.terkunci) {
      label = 'Level ${reward.levelMinimal}';
      background = Colors.white;
      foreground = RewardsColors.muted;
      borderColor = RewardsColors.border;
    } else if (reward.stok <= 0) {
      label = 'Habis';
      background = RewardsColors.dangerSoft;
      foreground = RewardsColors.danger;
    } else if (reward.kategori == 'lingkungan') {
      label = 'Impact';
      background = RewardsColors.green700;
      foreground = Colors.white;
    } else {
      label = 'Slot ${reward.stok}';
      background = Colors.white;
      foreground = RewardsColors.green700;
      borderColor = RewardsColors.mintBorder;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: borderColor == null ? null : Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }

  Widget _buildBody() {
    final status = _statusStyle();
    final buttonLabel = reward.terkunci
        ? 'Terkunci (Lv${reward.levelMinimal})'
        : reward.stok <= 0
        ? 'Stok Habis'
        : 'Tukar';

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reward.labelKategori.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.65,
              color: reward.terkunci
                  ? RewardsColors.muted
                  : RewardsColors.green700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            reward.nama,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: RewardsColors.ink,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            reward.deskripsi.isEmpty
                ? 'Belum ada deskripsi.'
                : reward.deskripsi,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              height: 1.3,
              color: RewardsColors.muted,
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.monetization_on_outlined,
                      size: 12,
                      color: RewardsColors.green700,
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: formatPoints(reward.hargaPoin),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: RewardsColors.ink,
                                ),
                              ),
                              const TextSpan(
                                text: ' poin',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: RewardsColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: status.background,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    status.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: status.foreground,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _available && !redeeming ? onRedeem : null,
              style: FilledButton.styleFrom(
                backgroundColor: RewardsColors.green700,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _available
                    ? RewardsColors.green700
                    : const Color(0xFFE8EFEB),
                disabledForegroundColor: _available
                    ? Colors.white
                    : RewardsColors.muted,
                minimumSize: const Size(0, 33),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: redeeming
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(buttonLabel, style: TextStyle(fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }

  _RewardStatus _statusStyle() {
    if (reward.terkunci) {
      return const _RewardStatus(
        label: 'Terbatas',
        background: RewardsColors.amberSoft,
        foreground: RewardsColors.amber,
      );
    }
    if (reward.stok <= 0) {
      return const _RewardStatus(
        label: 'Habis',
        background: RewardsColors.dangerSoft,
        foreground: RewardsColors.danger,
      );
    }
    return const _RewardStatus(
      label: 'Cukup Poin',
      background: RewardsColors.mint,
      foreground: RewardsColors.green900,
    );
  }
}

class _RewardStatus {
  const _RewardStatus({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;
}
