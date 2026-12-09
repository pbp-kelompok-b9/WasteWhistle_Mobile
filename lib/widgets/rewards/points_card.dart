import 'dart:math' as math;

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

    return CustomPaint(
      foregroundPainter: _DashedRoundedBorderPainter(
        color: RewardsColors.mintBorder,
        radius: 18,
        strokeWidth: 1.3,
        dashLength: 6,
        gapLength: 4,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: RewardsColors.green900.withValues(alpha: 0.035),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: RewardsColors.ink,
                      ),
                    ),
                    const TextSpan(
                      text: '  Eco-Points',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: RewardsColors.green900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Level ${data.level}. ${formatPoints(data.poinKeLevelBerikutnya)} more points to reach Level ${data.level + 1}.',
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: RewardsColors.muted,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (var index = 0; index < dots.length; index++) ...[
                    _PointDot(filled: dots[index]),
                    if (index < dots.length - 1) const SizedBox(width: 7),
                  ],
                ],
              ),
            ] else
              const Text(
                'Poin belum tersedia.',
                style: TextStyle(fontSize: 11, color: RewardsColors.muted),
              ),
          ],
        ),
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
          width: 168,
          height: 32,
          decoration: BoxDecoration(
            color: RewardsColors.mintSoft,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: 220,
          height: 12,
          decoration: BoxDecoration(
            color: RewardsColors.mintSoft,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            for (var index = 0; index < 10; index++) ...[
              _PointDot(filled: index < 5),
              if (index < 9) const SizedBox(width: 7),
            ],
          ],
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
    if (filled) {
      return Container(
        width: 18,
        height: 18,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: RewardsColors.green700,
        ),
      );
    }

    return SizedBox(
      width: 18,
      height: 18,
      child: CustomPaint(
        painter: _DashedCirclePainter(
          color: RewardsColors.green300,
          strokeWidth: 1.2,
          dashLength: 3.5,
          gapLength: 2.5,
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({
    required this.color,
    required this.strokeWidth,
    required this.dashLength,
    required this.gapLength,
  });

  final Color color;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addOval(
        Rect.fromCircle(
          center: size.center(Offset.zero),
          radius: size.shortestSide / 2 - strokeWidth / 2,
        ),
      );
    _paintDashedPath(
      canvas,
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
      dashLength,
      gapLength,
    );
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dashLength != dashLength ||
        oldDelegate.gapLength != gapLength;
  }
}

class _DashedRoundedBorderPainter extends CustomPainter {
  const _DashedRoundedBorderPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
    required this.dashLength,
    required this.gapLength,
  });

  final Color color;
  final double radius;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    _paintDashedPath(
      canvas,
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
      dashLength,
      gapLength,
    );
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dashLength != dashLength ||
        oldDelegate.gapLength != gapLength;
  }
}

void _paintDashedPath(
  Canvas canvas,
  Path path,
  Paint paint,
  double dashLength,
  double gapLength,
) {
  for (final metric in path.computeMetrics()) {
    var distance = 0.0;
    while (distance < metric.length) {
      final next = math.min(distance + dashLength, metric.length);
      canvas.drawPath(metric.extractPath(distance, next), paint);
      distance = next + gapLength;
    }
  }
}
