import 'package:flutter/material.dart';
import '../widgets/gradient_continue_button.dart';
import 'complete_biodata_screen.dart';
import 'main_navigation_screen.dart';

// Layar konfirmasi pendaftaran berhasil dengan opsi melengkapi biodata profil
class VerifySuccessScreen extends StatelessWidget {
  const VerifySuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children: [
              const SizedBox(height: 24),

              const Text(
                'Resika',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                ),
              ),

              const Spacer(flex: 2),

              Center(
                child: Image.asset(
                  'assets/icons/Logo Resika App.png',
                  width: 120,
                  height: 120,
                  fit: BoxFit.contain,
                ),
              ),

              const SizedBox(height: 32),

              const Text(
                'Kenali Resika lebih jauh.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),

              const SizedBox(height: 16),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  'Resika adalah aplikasi penjemputan sampah dan daur ulang '
                  'dengan bank sampah digital, dirancang agar gaya hidup bersih '
                  'dan ramah lingkungan menjadi lebih mudah bagi semua orang.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: Color(0xFF888888),
                  ),
                ),
              ),

              const Spacer(flex: 3),

              // Tombol persetujuan untuk melengkapi profil sekarang
              GradientContinueButton(
                label: 'Ya, Lengkapi Profil Saya',
                isEnabled: true,
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => const CompleteBiodataScreen(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 14),

              // Tombol untuk melewati pengisian biodata
              GestureDetector(
                onTap: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => const MainNavigationScreen(),
                    ),
                    (route) => false,
                  );
                },
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.grey.shade400,
                      width: 1.2,
                    ),
                    color: Colors.white,
                  ),
                  child: const Center(
                    child: Text(
                      'Mungkin Nanti',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF3A3A3A),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
