import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:google_fonts/google_fonts.dart';

import '../widgets/bottom_navigation.dart';
import 'education.dart';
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
                        Text
                        (
                          "Waste Whistle",
                          style: TextStyle
                          (
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                ),
            ),
        ),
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
          foregroundColor: Colors.white,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      body: _pages[_currentIndex],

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
    return Center
    (
      child: Column
      (
        mainAxisSize: MainAxisSize.max,
        children: 
        [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Container
            (
              padding: EdgeInsetsGeometry.all(20.0),
              height: 128,
              alignment: Alignment.centerLeft,
              decoration: wasteWhistleBoxDecoration(), 
              child: Text
              (
              "Selamat Pagi, Test",
              style: TextStyle
              (
                  color: Colors.black,
                  fontSize: 20,
                  fontWeight: FontWeight.bold 
              )
              ),
            ),
          ),
          SizedBox(height: 16),
        ],
      ),
    );
  }

  BoxDecoration wasteWhistleBoxDecoration() {
    return BoxDecoration
            (
                borderRadius: BorderRadiusGeometry.circular(20),
                border: Border.all(
                  color: const Color(0x0A002115),
                  width: 0.8,
                  ),
                color: Colors.white,
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x12002115),
                      blurRadius: 12,
                      spreadRadius: 1,
                      offset: Offset(0, 3),
                      ),
                ]
            );
  }
}
