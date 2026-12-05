import 'package:material_ui/material_ui.dart';

const reportGreen = Color(0xff006c49);
const reportSurface = Color(0xfff7f9f8);

class ReportBanner extends StatelessWidget {
  const ReportBanner(this.title, {super.key, required this.caption});
  final String title, caption;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xff103c31), Color(0xff08714e)],
      ),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            caption,
            style: const TextStyle(
              color: Color(0xffadedd2),
              letterSpacing: 1,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
}
