import 'package:material_ui/material_ui.dart';

class EducationPage extends StatefulWidget {
  const EducationPage({super.key});

  @override
  State<EducationPage> createState() => _EducationPageState();
}

class _EducationPageState extends State<EducationPage> {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: _EducationHeader()
    );
  }
}

class _EducationHeader extends StatelessWidget {
  const _EducationHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff0a3025), Color(0xff10704f)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -22,
            bottom: -24,
            child: Icon(Icons.radar, size: 144, color: Color(0x224de3a4)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PANDUAN & EDUKASI SAMPAH',
                  style: TextStyle(
                    color: Color(0xffa4efd2),
                    letterSpacing: 1,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Semantics(
                  header: true,
                  child: const Text(
                    'Edukasi Sampah',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Belajar tentang sampah, pemilahan, dan cara penanganannya',
                  style: TextStyle(color: Color(0xffd5f2e7), fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}