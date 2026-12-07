import 'package:material_ui/material_ui.dart';

import '../../models/reward_summary.dart';
import 'rewards_style.dart';

class PointsCard extends StatelessWidget {
  const PointsCard({
    super.key,
    required this.summary,
    required this.loading,
    required this.hasError,
    required this.onRetry,
  });

  final RewardSummary? summary;
  final bool loading;
  final bool hasError;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final data = summary;
    final rawDots = data?.dots ?? const <bool>[];
    final dots = List<bool>.generate(
      10,
      (index) => index < rawDots.length && rawDots[index],
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RewardsColors.border),
        boxShadow: [
          BoxShadow(
            color: RewardsColors.green900.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'SALDO POIN KAMU',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.15,
                    color: RewardsColors.muted,
                  ),
                ),
              ),
              _TierBadge(level: data?.level ?? 1),
            ],
          ),
          const SizedBox(height: 8),
          if (loading)
            const _PointsLoading()
          else if (hasError)
            _PointsError(onRetry: onRetry)
          else if (data != null) ...[
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: formatPoints(data.totalPoin),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.7,
                      color: RewardsColors.ink,
                    ),
                  ),
                  const TextSpan(
                    text: '  Eco-Points',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: RewardsColors.green700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Level ${data.level}: ${levelTitle(data.level)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: RewardsColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${formatPoints(data.poinKeLevelBerikutnya)} poin lagi menuju Level ${data.level + 1}',
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9,
                      color: RewardsColors.muted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var index = 0; index < dots.length; index++) ...[
                  _PointDot(filled: dots[index]),
                  if (index < dots.length - 1) const SizedBox(width: 5),
                ],
                const Spacer(),
                const Icon(
                  Icons.lock_outline,
                  size: 12,
                  color: RewardsColors.muted,
                ),
              ],
            ),
          ] else
            const Text(
              'Poin belum tersedia.',
              style: TextStyle(fontSize: 11, color: RewardsColors.muted),
            ),
        ],
      ),
    );
  }
}

class _TierBadge extends StatelessWidget {
  const _TierBadge({required this.level});

  final int level;

  String get _label {
    if (level >= 4) {
      return 'Tingkat Ahli';
    }
    if (level >= 2) {
      return 'Tingkat Penggemar';
    }
    return 'Tingkat Pemula';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: RewardsColors.mint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.workspace_premium_outlined,
            size: 11,
            color: RewardsColors.green700,
          ),
          const SizedBox(width: 4),
          Text(
            _label,
            style: const TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              color: RewardsColors.green700,
            ),
          ),
        ],
      ),
    );
  }
}

class _PointsLoading extends StatelessWidget {
  const _PointsLoading();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 132,
          height: 27,
          decoration: BoxDecoration(
            color: RewardsColors.mintSoft,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          height: 11,
          decoration: BoxDecoration(
            color: RewardsColors.mintSoft,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 9),
        Container(
          width: 200,
          height: 11,
          decoration: BoxDecoration(
            color: RewardsColors.mintSoft,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ],
    );
  }
}

class _PointsError extends StatelessWidget {
  const _PointsError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Gagal memuat poin.',
            style: TextStyle(fontSize: 11, color: RewardsColors.muted),
          ),
        ),
        TextButton(
          onPressed: onRetry,
          style: TextButton.styleFrom(
            foregroundColor: RewardsColors.green700,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(0, 30),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'Coba lagi',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _PointDot extends StatelessWidget {
  const _PointDot({required this.filled});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 13,
      height: 13,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? RewardsColors.green700 : RewardsColors.mintSoft,
        border: filled
            ? null
            : Border.all(color: RewardsColors.mintBorder, width: 1.2),
      ),
    );
  }
}
