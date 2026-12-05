import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../reporting/report_api.dart';
import '../reporting/report_form.dart';
import '../widgets/bottom_navigation.dart';

class ReportWastePage extends StatefulWidget {
  const ReportWastePage({super.key, this.tabIndex = 0, this.api});
  final int tabIndex;
  final ReportApi? api;
  @override
  State<ReportWastePage> createState() => _ReportWastePageState();
}

class _ReportWastePageState extends State<ReportWastePage> {
  late final ReportApi api = widget.api ?? ReportApi.shared;
  final username = TextEditingController(), password = TextEditingController();
  String? error;
  bool busy = false;
  @override
  void dispose() {
    username.dispose();
    password.dispose();
    super.dispose();
  }

  void failure(Object e) {
    if (!mounted) return;
    setState(() {
      error = e is ReportError
          ? e.message
          : 'Respons server tidak dapat dibaca.';
    });
  }

  Future<void> login() async {
    if (busy) return;
    if (username.text.trim().isEmpty || password.text.isEmpty) {
      setState(
        () => error = 'Isi nama pengguna dan kata sandi akun WasteWhistle.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await api.login(username.text.trim(), password.text);
      if (!mounted) return;
      password.clear();
    } catch (e) {
      failure(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: reportSurface,
      appBar: AppBar(
        backgroundColor: reportSurface,
        leading: BackButton(onPressed: () => Navigator.pop(context)),
        title: Row(
          children: [
            SvgPicture.asset('assets/icons/favicon.svg', width: 24),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Waste Whistle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (api.signedIn)
            IconButton(
              tooltip: 'Keluar dari Reporting',
              icon: const Icon(Icons.logout),
              onPressed: busy
                  ? null
                  : () => setState(() {
                      api.signOut();
                      error = null;
                      username.clear();
                    }),
            ),
        ],
      ),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: widget.tabIndex,
        onTap: (i) => Navigator.pop(context, i),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const ReportBanner('Laporan Saya', caption: 'PELAPORAN SAMPAH'),
                const SizedBox(height: 12),
                if (error != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                if (busy) const LinearProgressIndicator(),
                if (!api.signedIn)
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Masuk dengan akun WasteWhistle',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          TextField(
                            controller: username,
                            enabled: !busy,
                            decoration: const InputDecoration(
                              labelText: 'Nama pengguna',
                            ),
                            textInputAction: TextInputAction.next,
                          ),
                          TextField(
                            controller: password,
                            enabled: !busy,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Kata sandi',
                            ),
                            onSubmitted: (_) => login(),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: busy ? null : login,
                            child: const Text('Masuk'),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  const Text('Berhasil masuk ke Reporting.'),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
