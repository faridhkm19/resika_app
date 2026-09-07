import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'role_selection_screen.dart';

// Token warna konsisten dengan Design System
const Color _kSheetGradLeft = Color(0xFF5DA1D2);
const Color _kSheetGradRight = Color(0xFF66B054);

// Menampilkan bottom sheet opsi masuk atau buat akun baru
void showSignUpLoginSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    enableDrag: true,
    isDismissible: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    clipBehavior: Clip.antiAlias,
    isScrollControlled: true,
    builder: (ctx) => const _SignUpLoginSheet(),
  );
}

// Bottom sheet dialog untuk memilih login atau registrasi
class _SignUpLoginSheet extends StatelessWidget {
  const _SignUpLoginSheet();

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;
    final double bottomPadding = MediaQuery.of(context).padding.bottom;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: screenHeight * 0.42,
      ),
      child: Container(
        color: Colors.white,
        padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottomPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle garis penarik modal
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDDDDD),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            const Text(
              'Selamat Datang di Resika',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 8),

            const Text(
              'Aplikasi layanan jemput dan daur ulang sampah dengan bank sampah digital untuk lingkungan.',
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Color(0xFF555555),
              ),
            ),
            const SizedBox(height: 10),

            _buildDisclaimerText(),
            const SizedBox(height: 16),

            // Tombol pendaftaran akun baru
            _buildSignUpButton(context),
            const SizedBox(height: 10),

            // Tombol masuk ke akun yang sudah ada
            _buildLoginButton(context),
          ],
        ),
      ),
    );
  }

  // Widget teks persetujuan syarat ketentuan dan kebijakan privasi
  Widget _buildDisclaimerText() {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontSize: 12,
          height: 1.5,
          color: Color(0xFF888888),
        ),
        children: [
          const TextSpan(
            text: 'Dengan mendaftar atau masuk, Anda menyetujui ',
          ),
          TextSpan(
            text: 'Syarat dan Ketentuan',
            style: const TextStyle(
              color: Color(0xFF5DA1D2),
              decoration: TextDecoration.underline,
              decorationColor: Color(0xFF5DA1D2),
              fontWeight: FontWeight.w500,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () {
                // TODO: Buka halaman Terms of Service

              },
          ),
          const TextSpan(text: ' serta '),
          TextSpan(
            text: 'Kebijakan Privasi',
            style: const TextStyle(
              color: Color(0xFF5DA1D2),
              decoration: TextDecoration.underline,
              decorationColor: Color(0xFF5DA1D2),
              fontWeight: FontWeight.w500,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () {
                // TODO: Buka halaman Privacy Policy

              },
          ),
        ],
      ),
    );
  }

  // Helper: Tombol Sign Up dengan gradasi warna.

  Widget _buildSignUpButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).pop(); // Tutup modal terlebih dahulu.

        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const RoleSelectionScreen(),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        height: 48,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_kSheetGradLeft, _kSheetGradRight],
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0x335DA1D2),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: const Center(
          child: Text(
            "Buat Akun Baru",
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  // Helper: Tombol Login berupa outline.

  Widget _buildLoginButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).pop(); // Tutup modal terlebih dahulu.

        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      },
      child: Container(
        width: double.infinity,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Color(0xFF5DA1D2), // blue border
            width: 1.5,
          ),
        ),
        child: const Center(
          child: Text(
            'Masuk',
            style: TextStyle(
              color: Color(0xFF1A1A1A),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
