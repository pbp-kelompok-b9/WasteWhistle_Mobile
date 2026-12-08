import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class DashboardStatCard extends StatelessWidget {
  final String wasteBankCount;
  final String trashPointCount;
  final String myReportsCount;
  final String userPoints;

  const DashboardStatCard({
    super.key,
    this.wasteBankCount = '0',
    this.trashPointCount = '0',
    this.myReportsCount = '0',
    this.userPoints = '0',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCardItem(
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
              child: _StatCardItem(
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
              child: _StatCardItem(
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
              child: _StatCardItem(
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
}

class _StatCardItem extends StatelessWidget {
  final String title;
  final String value;
  final String? unitSuffix;
  final Color valueColor;
  final Color iconBg;
  final Color iconColor;
  final IconData icon;

  const _StatCardItem({
    required this.title,
    required this.value,
    this.unitSuffix,
    required this.valueColor,
    required this.iconBg,
    required this.iconColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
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
      ),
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
                  unitSuffix!,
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
}
