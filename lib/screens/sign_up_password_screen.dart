import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_help_button.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';
import 'sign_up_pin_screen.dart';

// Layar pembuatan kata sandi untuk akun baru
class SignUpPasswordScreen extends StatefulWidget {
  const SignUpPasswordScreen({
    super.key,
    required this.phoneNumber,
    required this.email,
  });

  final String phoneNumber;
  final String email;

  @override
  State<SignUpPasswordScreen> createState() => _SignUpPasswordScreenState();
}

class _SignUpPasswordScreenState extends State<SignUpPasswordScreen> {
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  // Validasi panjang kata sandi minimal 8 karakter
  bool get _isPasswordValid => _passwordController.text.length >= 8;

  // Membuat akun baru di Firebase Auth dan inisialisasi profil di Firestore
  Future<void> _onContinue() async {
    if (!_isPasswordValid || _isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final UserCredential credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: widget.email,
        password: _passwordController.text,
      );

      final String uid = credential.user!.uid;

      // Inisialisasi dokumen data pengguna awal di Firestore
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'full_name': '',
        'email': widget.email,
        'phone_number': widget.phoneNumber,
        'phone_verified': true,
        'role': 'resident',
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'resicoin_balance': 0,
        'eco_score': 0,
        'recycling_level': 1,
        'recycling_breakdown': <String, dynamic>{},
      });

      if (!mounted) return;

      setState(() => _isLoading = false);

      // Setelah akun Firebase dibuat, arahkan ke layar PIN
      // PIN akan disimpan ke Firestore, lalu baru ke VerifySuccessScreen
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const SignUpPinScreen(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String message;
      switch (e.code) {
        case 'email-already-in-use':
          message =
              'Email sudah terdaftar, silakan gunakan email lain atau login.';
          break;
        case 'weak-password':
          message = 'Password terlalu lemah, gunakan minimal 8 karakter.';
          break;
        case 'invalid-email':
          message = 'Format email tidak valid.';
          break;
        case 'network-request-failed':
          message =
              'Tidak ada koneksi internet, silakan periksa jaringan Anda.';
          break;
        default:
          message = 'Terjadi kesalahan: ${e.message}';
      }
      setState(() {
        _isLoading = false;
        _errorMessage = message;
      });
    } catch (e) {
      if (!mounted) return;
      debugPrint('Account creation failed: $e');
      setState(() {
        _isLoading = false;
        _errorMessage = 'Terjadi kesalahan, silakan coba lagi.';
      });
    }
  }

  // Lifecycle widget.
  @override
  void initState() {
    super.initState();
    _passwordController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  // Build tampilan utama.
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
              // Header halaman.
              ResikaPageHeader(
                title: 'Daftar',
                onBackPressed: () => Navigator.of(context).pop(),
                trailing: ResikaHelpButton(
                  onPressed: () {
                    // TODO: Buka selector bahasa
                  },
                ),
              ),

              const SizedBox(height: 20),

              // Judul.
              const Text(
                'Buat Kata Sandi Anda',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 8),

              // Subjudul.
              const Text(
                'Untuk mengamankan akun dan mengakses seluruh fitur',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Color(0xFF888888),
                ),
              ),

              const SizedBox(height: 28),

              // Kotak isian password dengan tombol tampilkan/sembunyikan.
              Stack(
                children: [
                  ResikaTextField(
                    label: 'Kata Sandi',
                    hintText: 'Min. 8 karakter',
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                  ),
                  // Tombol visibilitas dioverlay di sisi kanan field.
                  Positioned(
                    right: 4,
                    // Offset ke bawah untuk melewati teks label.
                    bottom: 4,
                    child: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                        size: 20,
                        color: Colors.grey.shade500,
                      ),
                      splashRadius: 20,
                      onPressed: () {
                        setState(
                            () => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                ],
              ),

              // Peringatan panjang password.
              if (_passwordController.text.isNotEmpty &&
                  !_isPasswordValid) ...[
                const SizedBox(height: 8),
                const Text(
                  'Password harus minimal 8 karakter.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.orange,
                    height: 1.4,
                  ),
                ),
              ],

              // Pesan error.
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.red,
                    height: 1.4,
                  ),
                ),
              ],

              const Spacer(),

              // Tombol lanjut atau indikator loading.
              _isLoading
                  ? const Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    )
                  : GradientContinueButton(
                      label: 'Lanjutkan',
                      isEnabled: _isPasswordValid,
                      onPressed: _onContinue,
                    ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
