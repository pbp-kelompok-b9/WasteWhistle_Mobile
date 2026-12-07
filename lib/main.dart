import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'services/api_client.dart';
import 'services/auth_state.dart';

import 'screens/menu.dart';

const _green = Color(0xff006c49);
const _background = Color(0xfff8f8fd);

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.apiClient});

  final ApiClient? apiClient;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>(create: (_) => apiClient ?? ApiClient()),
        ChangeNotifierProvider(
          create: (context) => AuthState(context.read<ApiClient>()),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Waste Whistle',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: _green,
            secondary: _background,
          ),
          scaffoldBackgroundColor: _background, // background utama
          useMaterial3: true,
          textTheme: GoogleFonts.plusJakartaSansTextTheme(),
        ),
        home: const MyHomePage(),,
      ),
    );
  }
}
