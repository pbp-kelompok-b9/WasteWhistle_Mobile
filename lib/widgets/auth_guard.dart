import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../screens/login_screen.dart';
import '../services/auth_state.dart';

Future<bool> ensureLoggedIn(BuildContext context) async {
  if (context.read<AuthState>().isLoggedIn) return true;
  final loggedIn = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (_) => const LoginScreen()),
  );
  return loggedIn ?? false;
}

Future<bool> ensureStaff(BuildContext context) async {
  final auth = context.read<AuthState>();
  if (auth.isStaff) return true;
  if (auth.isLoggedIn) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aksi ini khusus untuk staff.')),
      );
    }
    return false;
  }

  final loggedIn = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (_) => const LoginScreen()),
  );
  if (!context.mounted) return false;
  final isStaff = context.read<AuthState>().isStaff;
  if (loggedIn == true && !isStaff) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Akun ini tidak memiliki akses staff.')),
    );
  }
  return loggedIn == true && isStaff;
}
