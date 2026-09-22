import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/tracking_simulator.dart';
import 'activity_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

// Data tab navigasi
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


// Warna gradasi tab aktif
const Color _kGradientLeft  = Color(0xFF5DA1D2);
const Color _kGradientRight = Color(0xFF66B054);

// Pembungkus navigasi utama
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  StreamSubscription<QuerySnapshot>? _pickupSub;
  StreamSubscription<QuerySnapshot>? _recyclingSub;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    // Inisialisasi pelacakan di latar belakang
    TrackingSimulator.instance.initGlobalListener();
    _initInAppNotifications();
  }

  void _initInAppNotifications() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    _pickupSub = FirebaseFirestore.instance
        .collection('pickup_requests')
        .where('user_id', isEqualTo: uid)
        .snapshots()
        .listen((snapshot) {
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.modified) {
          final data = change.doc.data() as Map<String, dynamic>?;
          final status = data?['status'] ?? '';
          if (status == 'in_process') {
            _showNotification('Penjemputanmu sedang diproses oleh kurir!');
          } else if (status == 'history') {
            _showNotification('Penjemputan telah selesai dilakukan.');
          }
        }
      }
    });

    _recyclingSub = FirebaseFirestore.instance
        .collection('recycling_reports')
        .where('user_id', isEqualTo: uid)
        .snapshots()
        .listen((snapshot) {
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.modified) {
          final data = change.doc.data() as Map<String, dynamic>?;
          final status = data?['verification_status'] ?? '';
          final coins = data?['coin_awarded'] ?? 0;
          if (status == 'approved') {
            _showNotification('Laporan disetujui! Kamu mendapat +$coins ResiCoin 🎉');
          } else if (status == 'rejected') {
            _showNotification('Laporan daur ulang ditolak oleh operator.');
          }
        }
      }
    });
  }

  void _showNotification(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: const Color(0xFF66B054), // Hijau Resika
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  void dispose() {
    _pickupSub?.cancel();
    _recyclingSub?.cancel();
    super.dispose();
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

// Bilah navigasi bawah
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

// Tombol ikon tab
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
          // Latar belakang nonaktif
          Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
          ),
          
          // Latar belakang aktif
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

          // Ikon tab navigasi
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
