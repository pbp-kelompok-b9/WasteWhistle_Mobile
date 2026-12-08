import 'package:material_ui/material_ui.dart';

import '../../models/reward_summary.dart';
import 'rewards_style.dart';

class RewardsHero extends StatelessWidget {
  const RewardsHero({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF064E3B), Color(0xFF0B6B50)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -28,
            top: -36,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            right: 36,
            bottom: -52,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.1),
                  width: 14,
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 18, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0xFF86EFAC),
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox(width: 5, height: 5),
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'ECO-POINTS REWARDS CATALOG',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.05,
                          color: Color(0xFFBBF7D0),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10),
                Text(
                  'Rewards & Voucher',
                  style: TextStyle(
                    fontSize: 25,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Tukarkan Eco-Points kumpulmu dengan berbagai penawaran menarik, diskon merchant, hingga aksi nyata pelestarian lingkungan.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.55,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFFD1FAE5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RewardsQuickActions extends StatelessWidget {
  const RewardsQuickActions({
    super.key,
    required this.summaryFuture,
    required this.onVoucherTap,
    required this.onProfileTap,
  });

  final Future<RewardSummary> summaryFuture;
  final VoidCallback onVoucherTap;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        FutureBuilder<RewardSummary>(
          future: summaryFuture,
          builder: (context, snapshot) {
            final count = snapshot.data?.redemptions.length;
            final label = count == null ? 'Voucher' : 'Voucher ($count)';
            return _OutlinePillButton(
              icon: Icons.confirmation_number_outlined,
              label: label,
              onTap: onVoucherTap,
            );
          },
        ),
        const SizedBox(width: 8),
        Material(
          color: Colors.white,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onProfileTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: RewardsColors.border),
              ),
              child: const Icon(
                Icons.person_outline,
                size: 17,
                color: RewardsColors.green700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OutlinePillButton extends StatelessWidget {
  const _OutlinePillButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: StadiumBorder(side: BorderSide(color: RewardsColors.mintBorder)),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: RewardsColors.green700),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: RewardsColors.green700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
