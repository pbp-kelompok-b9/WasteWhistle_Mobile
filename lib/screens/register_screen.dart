import 'dart:convert';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/api_client.dart';
import '../services/auth_state.dart';

const _authGreen = Color(0xff11734f);
const _authInk = Color(0xff16241f);
const _authMuted = Color(0xff6c7d75);
const _authBorder = Color(0xffccdcd3);
const _authBackground = Color(0xfff7f9f8);

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.isInitial = false});

  final bool isInitial;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password1 = TextEditingController();
  final _password2 = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _username.dispose();
    _password1.dispose();
    _password2.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      await context.read<AuthState>().register(
        _username.text.trim(),
        _password1.text,
        _password2.text,
      );
      if (!mounted) return;

      if (widget.isInitial) {
        await Navigator.pushNamed<void>(context, '/login');
      } else {
        Navigator.pop(context, true);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_registrationError(error))));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat terhubung ke server.')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _registrationError(ApiException error) {
    try {
      final body = jsonDecode(error.message);
      if (body is Map<String, dynamic>) {
        final messages = <String>[];
        for (final entry in body.entries) {
          final values = entry.value;
          if (values is List) {
            messages.addAll(
              values.map((value) {
                if (value is Map<String, dynamic>) {
                  return value['message']?.toString() ?? value.toString();
                }
                return value.toString();
              }),
            );
          }
        }
        if (messages.isNotEmpty) return messages.join('\n');
      }
    } catch (_) {
      // Fall through to the generic response below.
    }
    return error.statusCode == 400
        ? 'Data pendaftaran belum valid. Periksa username dan kata sandi.'
        : 'Pendaftaran gagal (${error.statusCode}).';
  }

  Widget _buildHeroSection({required bool isWide}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          isWide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xffe5f5ec),
            borderRadius: BorderRadius.circular(99),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.eco_rounded,
                size: 15,
                color: Color(0xff115d3f),
              ),
              SizedBox(width: 6),
              Text(
                'Selamat Datang',
                style: TextStyle(
                  color: Color(0xff115d3f),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Bersihkan sampah dan belajar mendaur ulang.',
          textAlign: isWide ? TextAlign.start : TextAlign.center,
          style: TextStyle(
            color: _authInk,
            fontSize: isWide ? 31 : 25,
            height: 1.22,
            fontWeight: FontWeight.w700,
            letterSpacing: -.4,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Waste Whistle menyatukan masyarakat untuk menyelesaikan masalah sampah bersama, melaporkan titik sampah dan mengambil tugas pembersihan!',
          textAlign: isWide ? TextAlign.start : TextAlign.center,
          style: const TextStyle(
            color: _authMuted,
            fontSize: 13.5,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildFormCard(BuildContext context, {required bool isWide}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xffd8e6de)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 20,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Gabung Waste Whistle',
              textAlign: isWide ? TextAlign.start : TextAlign.center,
              style: const TextStyle(
                color: _authInk,
                fontSize: 25,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Gabung untuk melaporkan sampah dan buat dunia menjadi lebih baik.',
              textAlign: isWide ? TextAlign.start : TextAlign.center,
              style: const TextStyle(
                color: _authMuted,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _username,
              enabled: !_submitting,
              decoration: _registerFieldDecoration('Nama pengguna'),
              textInputAction: TextInputAction.next,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nama pengguna wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _password1,
              enabled: !_submitting,
              obscureText: true,
              decoration: _registerFieldDecoration('Kata sandi'),
              textInputAction: TextInputAction.next,
              validator: (value) => value == null || value.isEmpty
                  ? 'Kata sandi wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _password2,
              enabled: !_submitting,
              obscureText: true,
              decoration: _registerFieldDecoration('Konfirmasi kata sandi'),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Konfirmasi kata sandi wajib diisi.';
                }
                if (value != _password1.text) {
                  return 'Konfirmasi kata sandi tidak sama.';
                }
                return null;
              },
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: _authGreen,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Buat akun'),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: TextButton(
                onPressed: _submitting
                    ? null
                    : widget.isInitial
                        ? () => Navigator.pushNamed<void>(context, '/login')
                        : () => Navigator.pop(context),
                child: const Text.rich(
                  TextSpan(
                    style: TextStyle(color: _authMuted),
                    children: [
                      TextSpan(text: 'Sudah punya akun? '),
                      TextSpan(
                        text: 'Masuk',
                        style: TextStyle(
                          color: Color(0xff115d3f),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _authBackground,
    appBar: AppBar(
      backgroundColor: _authBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SvgPicture.asset(
            'assets/icons/favicon.svg',
            height: 24,
            width: 24,
          ),
          const SizedBox(width: 8),
          const Flexible(
            child: Text(
              'Waste Whistle',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    ),
    body: SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = widget.isInitial && constraints.maxWidth >= 860;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 48).clamp(0, double.infinity),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isWide ? 940 : 480),
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 6,
                              child: _buildHeroSection(isWide: true),
                            ),
                            const SizedBox(width: 40),
                            SizedBox(
                              width: 450,
                              child: _buildFormCard(context, isWide: true),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (widget.isInitial) ...[
                              _buildHeroSection(isWide: false),
                              const SizedBox(height: 24),
                            ],
                            _buildFormCard(context, isWide: false),
                          ],
                        ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

InputDecoration _registerFieldDecoration(String label) => InputDecoration(
  labelText: label,
  labelStyle: const TextStyle(color: _authMuted, fontSize: 13),
  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: _authBorder),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: _authGreen, width: 1.5),
  ),
  errorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: Colors.red),
  ),
  focusedErrorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: Colors.red),
  ),
);
