import 'package:flutter/material.dart';

import '../services/tracking_simulator.dart';
import 'activity_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

// Model data tab navigasi
class _NavTab {
  const _NavTab({required this.icon, required this.label});
  final IconData icon;
  final String label;
}

const List<_NavTab> _tabs = [
  _NavTab(icon: Icons.home,       label: 'Beranda'),
  _NavTab(icon: Icons.event_note, label: 'Aktivitas'),
  _NavTab(icon: Icons.person,     label: 'Profil'),
];


// Gradasi warna tab aktif
const Color _kGradientLeft  = Color(0xFF5DA1D2);
const Color _kGradientRight = Color(0xFF66B054);

// Layar pembungkus navigasi utama dengan floating bottom navigation bar
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    // Inisialisasi listener global agar simulasi tracking berjalan otomatis di background
    TrackingSimulator.instance.initGlobalListener();
  }

  static const List<Widget> _screens = [
    HomeScreen(),
    ActivityScreen(),
    ProfileScreen(),
  ];

  void _onTabTapped(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          Positioned(
            bottom: bottomInset + 12,
            left:   0,
            right:  0,
            child: _FloatingNavBar(
              currentIndex: _currentIndex,
              onTap: _onTabTapped,
            ),
          ),
        ],
      ),
    );
  }
}

// Widget floating navigation bar berbentuk pil melayang
class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const double _circleSize  = 56.0;
  static const double _barPadding  = 10.0;
  static const double _itemGap     = 10.0;

  @override
  Widget build(BuildContext context) { 
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: _barPadding,
          vertical:   _barPadding,
        ),
        decoration: BoxDecoration(
          color:        Colors.grey.shade200.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(50),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(_tabs.length, (i) {
            final bool isActive = i == currentIndex;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: _itemGap / 2),
              child: GestureDetector(
                onTap: () => onTap(i),
                child: _TabCircle(
                  icon:     _tabs[i].icon,
                  isActive: isActive,
                  size:     _circleSize,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

// Tombol ikon tab melingkar dengan animasi gradasi
class _TabCircle extends StatelessWidget {
  const _TabCircle({
    required this.icon,
    required this.isActive,
    required this.size,
  });

  final IconData icon;
  final bool isActive;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Latar belakang dasar (Inactive)
          Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
          ),
          
          // Latar belakang gradasi (Active) dengan fade-in/fade-out yang mulus
          AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            opacity: isActive ? 1.0 : 0.0,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin:  Alignment.topLeft,
                  end:    Alignment.bottomRight,
                  colors: [_kGradientLeft, _kGradientRight],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
            ),
          ),

          // Ikon dengan animasi cross-fade saat warnanya berubah
          Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              switchInCurve: Curves.easeInOut,
              switchOutCurve: Curves.easeInOut,
              child: Icon(
                icon,
                key: ValueKey<bool>(isActive),
                size: 26,
                color: isActive ? Colors.white : Colors.black54,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
