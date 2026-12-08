import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config.dart';
import '../../widgets/reporting/report_form.dart';

const educationFormInk = Color(0xff10231b);
const educationFormBorder = Color(0xffdceae2);

TextStyle educationFormInputTextStyle() => GoogleFonts.plusJakartaSans(
  fontSize: 13,
  fontWeight: FontWeight.w600,
  color: const Color(0xff101f19),
);

InputDecoration educationFormDecoration(
  String label, {
  String? hint,
  int? maxLength,
  Widget? prefixIcon,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: educationFormBorder),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    counterText: maxLength == null ? '' : null,
    alignLabelWithHint: true,
    prefixIcon: prefixIcon,
    filled: true,
    fillColor: const Color(0xfff8fbf9),
    labelStyle: GoogleFonts.plusJakartaSans(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: const Color(0xff64766d),
    ),
    hintStyle: GoogleFonts.plusJakartaSans(
      fontSize: 12.5,
      color: const Color(0xff8ca096),
    ),
    errorStyle: GoogleFonts.plusJakartaSans(fontSize: 11),
    prefixIconColor: const Color(0xff64766d),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: reportGreen, width: 1.6),
    ),
    errorBorder: border.copyWith(
      borderSide: const BorderSide(color: Color(0xffdc2626)),
    ),
    focusedErrorBorder: border.copyWith(
      borderSide: const BorderSide(color: Color(0xffdc2626), width: 1.6),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  );
}

Widget educationFormSection({
  required IconData icon,
  required String title,
  required String subtitle,
  required List<Widget> children,
}) => Container(
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: const Color(0xffe2ede6)),
    boxShadow: const [
      BoxShadow(color: Color(0x0E002115), blurRadius: 12, offset: Offset(0, 3)),
    ],
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xffdcf3e4),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: const Color(0xff0c4a35)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    color: const Color(0xff101f19),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: const Color(0xff64766d),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      ...children,
    ],
  ),
);

Widget educationFormSubmitButton({
  required bool saving,
  required VoidCallback? onPressed,
  required VoidCallback onCancel,
  required String label,
}) {
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xffe2ede6)),
    ),
    child: Row(
      children: [
        Expanded(
          flex: 2,
          child: OutlinedButton(
            onPressed: saving ? null : onCancel,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xff64766d),
              side: const BorderSide(color: Color(0xffe2ede6)),
              shape: const StadiumBorder(),
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(
              'Batal',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 3,
          child: FilledButton.icon(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: reportGreen,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            icon: saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_outlined, size: 18),
            label: Text(
              saving ? 'Menyimpan...' : label,
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

Scaffold educationFormScaffold({required Widget body}) => Scaffold(
  backgroundColor: appBackgroundColor,
  appBar: AppBar(
    backgroundColor: appBackgroundColor,
    foregroundColor: educationFormInk,
    elevation: 0,
    scrolledUnderElevation: 0.5,
  ),
  body: body,
);

Widget educationFormLayout({
  required GlobalKey<FormState> formKey,
  required String heroTitle,
  required String heroCaption,
  required String heroSubtitle,
  required IconData sectionIcon,
  required String sectionTitle,
  required String sectionSubtitle,
  required List<Widget> fields,
  required Widget actions,
}) => Form(
  key: formKey,
  child: LayoutBuilder(
    builder: (context, constraints) {
      final isWide = constraints.maxWidth >= 760;
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              isWide ? 24 : 16,
              8,
              isWide ? 24 : 16,
              24,
            ),
            children: [
              ReportBanner(
                heroTitle,
                caption: heroCaption,
                subtitle: heroSubtitle,
              ),
              const SizedBox(height: 16),
              educationFormSection(
                icon: sectionIcon,
                title: sectionTitle,
                subtitle: sectionSubtitle,
                children: fields,
              ),
              const SizedBox(height: 14),
              actions,
            ],
          ),
        ),
      );
    },
  ),
);
