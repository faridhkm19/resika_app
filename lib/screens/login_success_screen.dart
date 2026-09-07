import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/gradient_continue_button.dart';
import 'main_navigation_screen.dart';

const Color _kBlue = Color(0xFF5DA1D2);

// Layar konfirmasi berhasil masuk (login) ke dalam akun
class LoginSuccessScreen extends StatefulWidget {
  const LoginSuccessScreen({super.key});

  @override
  State<LoginSuccessScreen> createState() => _LoginSuccessScreenState();
}

class _LoginSuccessScreenState extends State<LoginSuccessScreen> {
  int _countdown = 5;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 1) {
        setState(() {
          _countdown--;
        });
      } else {
        _timer?.cancel();
        _navigateToNext();
      }
    });
  }

  void _navigateToNext() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const MainNavigationScreen(),
      ),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.0),
                  child: Text(
                    'Semua Siap!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                ),
              ),

              const Spacer(flex: 3),

              // Ikon sukses terverifikasi
              Center(
                child: _SuccessIcon(),
              ),

              const SizedBox(height: 36),

              const Center(
                child: Text(
                  'Selamat',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  'Selamat, Anda berhasil masuk ke akun Anda. '
                  'Selamat menikmati layanan Resika!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: Color(0xFF888888),
                  ),
                ),
              ),

              const Spacer(flex: 4),

              // Keterangan countdown
              Center(
                child: Text(
                  'Otomatis masuk ke halaman utama dalam $_countdown detik...',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF888888),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Tombol menuju layar beranda utama
              GradientContinueButton(
                label: 'Mulai',
                isEnabled: true,
                onPressed: () {
                  _timer?.cancel();
                  _navigateToNext();
                },
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

// Widget animasi pop saat booking diterima (Dari Booking Success Screen)
class _SuccessIcon extends StatefulWidget {
  @override
  State<_SuccessIcon> createState() => _SuccessIconState();
}

class _SuccessIconState extends State<_SuccessIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _kBlue.withValues(alpha: 0.12),
        ),
        child: const Center(
          child: Icon(
            Icons.check_rounded,
            size: 64,
            color: _kBlue,
          ),
        ),
      ),
    );
  }
}
