import 'package:material_ui/material_ui.dart';

import '../../models/reward_summary.dart';
import 'reward_image.dart';
import 'rewards_style.dart';

class VoucherSection extends StatelessWidget {
  const VoucherSection({
    super.key,
    required this.summary,
    required this.loading,
    required this.hasError,
    required this.onRetry,
    required this.onUse,
  });

  final RewardSummary? summary;
  final bool loading;
  final bool hasError;
  final VoidCallback onRetry;
  final ValueChanged<RewardRedemption> onUse;

  @override
  Widget build(BuildContext context) {
    final redemptions = summary?.redemptions ?? const <RewardRedemption>[];

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RewardsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.confirmation_number_outlined,
                size: 16,
                color: RewardsColors.green700,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Voucher Saya',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: RewardsColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '(Redeemed)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: RewardsColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (loading)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: RewardsColors.green700,
                  ),
                )
              else
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: RewardsColors.mint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${redemptions.length} Aktif',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: RewardsColors.green900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (loading)
            const _VoucherLoading()
          else if (hasError)
            _VoucherError(onRetry: onRetry)
          else if (redemptions.isEmpty)
            const _VoucherEmpty()
          else
            for (var index = 0; index < redemptions.length; index++) ...[
              if (index > 0) const SizedBox(height: 8),
              _VoucherTile(
                voucher: redemptions[index],
                onUse: () => onUse(redemptions[index]),
              ),
            ],
        ],
      ),
    );
  }
}

class _VoucherTile extends StatelessWidget {
  const _VoucherTile({required this.voucher, required this.onUse});

  final RewardRedemption voucher;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final code = voucher.kode.isEmpty ? '-' : voucher.kode;
    final imageUrl = rewardImageUrl(voucher.gambar);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: RewardsColors.mintSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: RewardsColors.mintBorder),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 38,
              height: 38,
              child: imageUrl.isEmpty
                  ? const ColoredBox(
                      color: RewardsColors.mint,
                      child: Icon(
                        Icons.local_activity_outlined,
                        size: 19,
                        color: RewardsColors.green700,
                      ),
                    )
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const ColoredBox(
                            color: RewardsColors.mint,
                            child: Icon(
                              Icons.local_activity_outlined,
                              size: 19,
                              color: RewardsColors.green700,
                            ),
                          ),
                    ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  voucher.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: RewardsColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Kode: $code',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.2,
                    color: RewardsColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 28,
            child: FilledButton(
              onPressed: onUse,
              style: FilledButton.styleFrom(
                backgroundColor: RewardsColors.green700,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 28),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: const Text('Pakai'),
            ),
          ),
        ],
      ),
    );
  }
}

class _VoucherLoading extends StatelessWidget {
  const _VoucherLoading();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < 2; index++) ...[
          if (index > 0) const SizedBox(height: 8),
          Container(
            height: 58,
            decoration: BoxDecoration(
              color: RewardsColors.mintSoft,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ],
      ],
    );
  }
}

class _VoucherError extends StatelessWidget {
  const _VoucherError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: RewardsColors.mintSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: RewardsColors.border),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Gagal memuat voucher.',
              style: TextStyle(fontSize: 12, color: RewardsColors.muted),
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
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _VoucherEmpty extends StatelessWidget {
  const _VoucherEmpty();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        color: RewardsColors.mintSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: RewardsColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.redeem_outlined, size: 22, color: RewardsColors.muted),
          SizedBox(height: 6),
          Text(
            'Belum ada voucher yang ditukar',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: RewardsColors.ink,
            ),
          ),
          SizedBox(height: 2),
          Text(
            'Tukar poinmu dengan hadiah di atas.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: RewardsColors.muted),
          ),
        ],
      ),
    );
  }
}
