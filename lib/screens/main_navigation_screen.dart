import 'package:resika_app/core/utils/snackbar_utils.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../features/pickup/services/tracking_simulator.dart';
import 'activity_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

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


const Color _kGradientLeft  = Color(0xFF5DA1D2);
const Color _kGradientRight = Color(0xFF66B054);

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
          final data = change.doc.data();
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
          final data = change.doc.data();
          final status = data?['verification_status'] ?? '';
          final coins = (data?['coin_awarded'] as num?)?.toInt() ?? 0;
          if (status == 'approved' && coins > 0) {
            // Hanya tampil saat coin_awarded sudah terisi (setelah earnRecyclingReward selesai)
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
    SnackbarUtils.showCustomSnackBar(context, message, isError: false);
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

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) { 
    final screenWidth = MediaQuery.of(context).size.width;
    // Gunakan 390.0 sebagai referensi lebar layar standar (misal iPhone 12)
    final double scale = (screenWidth / 390.0).clamp(0.8, 1.3);

    final double circleSize = 56.0 * scale;
    final double barPadding = 10.0 * scale;
    final double itemGap    = 10.0 * scale;
    final double iconSize   = 26.0 * scale;
    return Center(
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: barPadding,
          vertical:   barPadding,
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
              padding: EdgeInsets.symmetric(horizontal: itemGap / 2),
              child: GestureDetector(
                onTap: () => onTap(i),
                child: _TabCircle(
                  icon:     _tabs[i].icon,
                  isActive: isActive,
                  size:     circleSize,
                  iconSize: iconSize,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _TabCircle extends StatelessWidget {
  const _TabCircle({
    required this.icon,
    required this.isActive,
    required this.size,
    required this.iconSize,
  });

  final IconData icon;
  final bool isActive;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
          ),
          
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

          Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              switchInCurve: Curves.easeInOut,
              switchOutCurve: Curves.easeInOut,
              child: Icon(
                icon,
                key: ValueKey<bool>(isActive),
                size: iconSize,
                color: isActive ? Colors.white : Colors.black54,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
