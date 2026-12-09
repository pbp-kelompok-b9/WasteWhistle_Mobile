import 'package:material_ui/material_ui.dart';

/// Shared green hero used at the top of the main app sections.
class PageHero extends StatelessWidget {
  const PageHero({
    super.key,
    required this.caption,
    required this.title,
    this.subtitle,
    this.icon = Icons.radar,
    this.badge,
  });

  final String caption;
  final String title;
  final String? subtitle;
  final IconData icon;
  final String? badge;

  @override
  Widget build(BuildContext context) => Container(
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
        Positioned(
          right: -22,
          bottom: -24,
          child: Icon(icon, size: 144, color: const Color(0x224de3a4)),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      caption.toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xffa4efd2),
                        letterSpacing: 1,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xffdcf3e4),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge!,
                        style: const TextStyle(
                          color: Color(0xff0c4a35),
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    color: Color(0xffd5f2e7),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
