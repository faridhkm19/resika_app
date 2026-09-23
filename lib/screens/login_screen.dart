import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_help_button.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';
import 'login_success_screen.dart';
import 'onboarding_screen.dart';
import 'sign_up_screen.dart';

// Halaman masuk akun
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController    = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading       = false;
  bool _submitted       = false;
  String? _errorMessage;

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  bool get _isEmailValid =>
      _emailController.text.isNotEmpty &&
      _emailRegex.hasMatch(_emailController.text.trim());

  bool get _isPasswordValid => _passwordController.text.isNotEmpty;

  bool get _isFormValid => _isEmailValid && _isPasswordValid;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_onFieldChanged);
    _passwordController.addListener(_onFieldChanged);
  }

  void _onFieldChanged() => setState(() {});

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Proses autentikasi pengguna
  Future<void> _onLogin() async {
    setState(() => _submitted = true);
    if (!_isFormValid || _isLoading) return;

    setState(() {
      _isLoading    = true;
      _errorMessage = null;
    });

    try {
      final userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email:    _emailController.text.trim(),
        password: _passwordController.text,
      );

      final uid = userCredential.user?.uid;
      String role = 'resident'; // Default
      
      if (uid != null) {
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
        if (userDoc.exists && userDoc.data()!.containsKey('role')) {
          role = (userDoc.data()!['role'] as String).trim().toLowerCase();
        }
      }

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => LoginSuccessScreen(role: role)),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Email atau password salah, silakan coba lagi.';
          break;
        case 'invalid-email':
          message = 'Format email tidak valid.';
          break;
        case 'user-disabled':
          message = 'Akun ini telah dinonaktifkan. Hubungi dukungan.';
          break;
        case 'network-request-failed':
          message = 'Tidak ada koneksi internet, silakan periksa jaringan Anda.';
          break;
        case 'too-many-requests':
          message = 'Terlalu banyak percobaan login. Coba lagi nanti.';
          break;
        default:
          message = 'Terjadi kesalahan, silakan coba lagi.';
      }

      setState(() {
        _isLoading    = false;
        _errorMessage = message;
      });
    } catch (e) {
      if (!mounted) return;
      debugPrint('LoginScreen: login failed — $e');
      setState(() {
        _isLoading    = false;
        _errorMessage = 'Terjadi kesalahan, silakan coba lagi.';
      });
    }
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
              ResikaPageHeader(
                title: 'Masuk',
                onBackPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => const OnboardingScreen(),
                    ),
                  );
                },
                trailing: ResikaHelpButton(
                  onPressed: () {
                    // Tombol bantuan
                  },
                ),
              ),

              const SizedBox(height: 28),

              ResikaTextField(
                label: 'Alamat Email',
                hintText: 'Masukkan Alamat Email Anda',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
              ),

              if (_submitted && !_isEmailValid) ...[
                const SizedBox(height: 8),
                Text(
                  _emailController.text.isEmpty
                      ? 'Email wajib diisi.'
                      : 'Format email tidak valid.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.red,
                    height: 1.4,
                  ),
                ),
              ],

              const SizedBox(height: 16),

              Stack(
                children: [
                  ResikaTextField(
                    label: 'Kata Sandi',
                    hintText: 'Masukkan Kata Sandi Anda',
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                  ),
                  Positioned(
                    right: 4,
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
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ],
              ),

              if (_submitted && !_isPasswordValid) ...[
                const SizedBox(height: 8),
                const Text(
                  'Kata sandi wajib diisi.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.red,
                    height: 1.4,
                  ),
                ),
              ],

              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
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

              _isLoading
                  ? const Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    )
                  : GradientContinueButton(
                      label: 'Masuk',
                      isEnabled: true,
                      onPressed: _onLogin,
                    ),

              const SizedBox(height: 12),

              // Tautan pembuatan akun
              GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SignUpScreen(),
                    ),
                  );
                },
                child: Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF5DA1D2),
                      width: 1.5,
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      'Buat Akun Baru',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A1A),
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
