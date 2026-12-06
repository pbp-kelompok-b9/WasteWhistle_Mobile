import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../services/auth_state.dart';
import '../widgets/bottom_navigation.dart';
import 'education/education.dart';
import 'login_screen.dart';
import 'report_waste.dart';
import 'rewards.dart';
import 'waste_bank.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _currentIndex = 0;

  // Urutannya harus sama dengan urutan di bottom navigation
  final List<Widget> _pages = const [
    HomeContent(),
    WasteBankPage(),
    EducationPage(),
    RewardsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthState>().isLoggedIn;
    return Scaffold(
      // === Top bar ===
      appBar: AppBar
      (
        centerTitle: false,
        title: InkWell(
            borderRadius: BorderRadius.circular(8), // Cleans up the splash shape corners
            onTap: () {setState(() => _currentIndex = 0 );},
            child: Padding
            (
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row
                (
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: 
                    [
                        SvgPicture.asset
                        (
                            'assets/icons/favicon.svg',
                            height: 24,
                            width: 24,
                        ),
                        const SizedBox(width: 8),
                        const Flexible(
                          child: Text(
                            "Waste Whistle",
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                ),
            ),
        ),
        actions: [
          if (isLoggedIn)
            IconButton(
              tooltip: 'Keluar',
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await context.read<AuthState>().logout();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Berhasil keluar.')),
                );
              },
            )
          else
            IconButton(
              tooltip: 'Masuk',
              icon: const Icon(Icons.login),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              },
            ),
        ],
        backgroundColor: Theme.of(context).colorScheme.secondary,
        foregroundColor: Colors.black,
      ),
      floatingActionButton: FloatingActionButton.extended
      (
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ReportWastePage())),
          tooltip: "Lapor Sampah",
          icon: const Icon(Icons.campaign),
          label: const Text("Lapor Sampah"),
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Theme.of(context).colorScheme.secondary,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),

      // === Bottom navigation ===
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _currentIndex,
        onTap: (index) 
        {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }
}

// Isi homepage (tab Beranda)
class HomeContent extends StatelessWidget {
  const HomeContent({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.eco, size: 80, color: Theme.of(context).colorScheme.primary),
          SizedBox(height: 16),
          Text(
            'Selamat datang di Waste Whistle!',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
        ],
      ),
    );
  }
}
