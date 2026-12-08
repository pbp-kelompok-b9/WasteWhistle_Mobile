import 'package:material_ui/material_ui.dart';

import '../../models/reward_summary.dart';
import '../page_hero.dart';
import 'rewards_style.dart';

class RewardsHero extends StatelessWidget {
  const RewardsHero({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageHero(
      caption: 'Eco-Points Rewards Catalog',
      title: 'Rewards & Voucher',
      subtitle: 'Tukarkan Eco-Points kumpulmu dengan berbagai penawaran menarik, diskon merchant, hingga aksi nyata pelestarian lingkungan',
      icon: Icons.redeem,
    );
  }
}

class RewardsQuickActions extends StatelessWidget {
  const RewardsQuickActions({
    super.key,
    required this.summaryFuture,
    required this.onVoucherTap,
  });

  final Future<RewardSummary> summaryFuture;
  final VoidCallback onVoucherTap;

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
