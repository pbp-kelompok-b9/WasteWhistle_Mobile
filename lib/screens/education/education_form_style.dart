import 'package:material_ui/material_ui.dart';

import '../../config.dart';

const educationFormInk = Color(0xff10231b);
const educationFormMuted = Color(0xff5d6f66);
const educationFormGreen = Color(0xff047857);
const educationFormBorder = Color(0xffdceae2);

InputDecoration educationFormDecoration(
  String label, {
  String? hint,
  int? maxLength,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: educationFormBorder),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    counterText: maxLength == null ? '' : null,
    filled: true,
    fillColor: Colors.white,
    labelStyle: const TextStyle(fontSize: 13, color: educationFormMuted),
    hintStyle: const TextStyle(fontSize: 13, color: educationFormMuted),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: educationFormGreen, width: 1.4),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
  );
}

Widget educationFormSubmitButton({
  required bool saving,
  required VoidCallback? onPressed,
  required String label,
}) => SizedBox(
  width: double.infinity,
  child: FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: educationFormGreen,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: saving
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
        : Text(
            label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
  ),
);

Scaffold educationFormScaffold({required String title, required Widget body}) =>
    Scaffold(
      backgroundColor: appBackgroundColor,
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.white,
        foregroundColor: educationFormInk,
      ),
      body: body,
    );
