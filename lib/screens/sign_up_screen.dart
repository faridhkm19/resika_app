import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_help_button.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';
import 'sign_up_otp_screen.dart';

// Warna utama halaman
const Color _kAccentBlue = Color(0xFF5DA1D2);

// Halaman pendaftaran (nomor telepon, email, dan kata sandi)
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _phoneController    = TextEditingController();
  final TextEditingController _emailController    = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController  = TextEditingController();

  bool _isLoading         = false;
  bool _submitted         = false;
  bool _obscurePassword   = true;
  bool _obscureConfirm    = true;
  String? _phoneErrorMessage;
  String? _emailErrorMessage;
  String? _errorMessage;

  // Regex validasi email
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  // Validasi nomor telepon (min. 10 digit)
  bool get _isPhoneValid =>
      _phoneController.text.replaceAll(RegExp(r'\D'), '').length >= 10;

  // Validasi format email
  bool get _isEmailValid =>
      _emailController.text.isNotEmpty &&
      _emailRegex.hasMatch(_emailController.text.trim());

  // Validasi panjang kata sandi
  bool get _isPasswordValid => _passwordController.text.length >= 8;

  // Validasi konfirmasi kata sandi
  bool get _isConfirmValid =>
      _confirmController.text.isNotEmpty &&
      _confirmController.text == _passwordController.text;

  bool get _isFormValid =>
      _isPhoneValid && _isEmailValid && _isPasswordValid && _isConfirmValid;

  // Validasi formulir dan lanjut ke OTP
  Future<void> _onContinue() async {
    setState(() {
      _submitted         = true;
      _phoneErrorMessage = null;
      _emailErrorMessage = null;
      _errorMessage      = null;
    });
    if (!_isFormValid || _isLoading) return;

    setState(() => _isLoading = true);

    final String rawPhone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    final String fullPhone = '+62$rawPhone';
    final String email     = _emailController.text.trim();

    try {
      // Cek nomor telepon sudah terdaftar
      final QuerySnapshot phoneSnap = await FirebaseFirestore.instance
          .collection('users')
          .where('phone_number', isEqualTo: fullPhone)
          .limit(1)
          .get();

      if (!mounted) return;

      if (phoneSnap.docs.isNotEmpty) {
        setState(() {
          _isLoading         = false;
          _phoneErrorMessage = 'Nomor telepon sudah terdaftar, silakan gunakan nomor lain atau login.';
        });
        return;
      }

      // Cek email sudah terdaftar
      final QuerySnapshot emailSnap = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (!mounted) return;

      if (emailSnap.docs.isNotEmpty) {
        setState(() {
          _isLoading         = false;
          _emailErrorMessage = 'Email sudah terdaftar, silakan gunakan email lain atau login.';
        });
        return;
      }
    } catch (e) {
      debugPrint('Firestore check failed: $e');
    }

    if (!mounted) return;

    // Buat kode OTP acak
    final String otp = (Random().nextInt(900000) + 100000).toString();

    setState(() => _isLoading = false);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SignUpOtpScreen(
          phoneNumber : fullPhone,
          generatedOtp: otp,
          email       : email,
          password    : _passwordController.text,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(() => setState(() {}));
    _emailController.addListener(() => setState(() {}));
    _passwordController.addListener(() => setState(() {}));
    _confirmController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  // Kode negara telepon
  Widget _buildCountryCode() {
    return Container(
      height: 55,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300, width: 1.2),
        color: Colors.white,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '+62',
            style: TextStyle(
              fontSize  : 14,
              fontWeight: FontWeight.w600,
              color     : Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.keyboard_arrow_down,
              size: 18, color: Colors.grey.shade500),
        ],
      ),
    );
  }

  // Field kata sandi dengan tombol show/hide
  Widget _buildPasswordField({
    required String label,
    required String hintText,
    required TextEditingController controller,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return Stack(
      children: [
        ResikaTextField(
          label      : label,
          hintText   : hintText,
          controller : controller,
          obscureText: obscure,
        ),
        Positioned(
          right : 4,
          bottom: 4,
          child: IconButton(
            icon: Icon(
              obscure ? Icons.visibility_off : Icons.visibility,
              size : 20,
              color: Colors.grey.shade500,
            ),
            splashRadius: 20,
            onPressed   : onToggle,
          ),
        ),
      ],
    );
  }

  // Teks persetujuan syarat & ketentuan
  Widget _buildDisclaimerText() {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: const TextStyle(
          fontSize: 12,
          height : 1.5,
          color  : Color(0xFF888888),
        ),
        children: [
          const TextSpan(
              text: 'Dengan mendaftar atau masuk, Anda menyetujui '),
          TextSpan(
            text : 'Syarat Ketentuan',
            style: const TextStyle(
              color          : _kAccentBlue,
              decoration     : TextDecoration.underline,
              decorationColor: _kAccentBlue,
              fontWeight     : FontWeight.w500,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () {
                // Buka syarat dan ketentuan
              },
          ),
          const TextSpan(text: ' dan '),
          TextSpan(
            text : 'Kebijakan Privasi',
            style: const TextStyle(
              color          : _kAccentBlue,
              decoration     : TextDecoration.underline,
              decorationColor: _kAccentBlue,
              fontWeight     : FontWeight.w500,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () {
                // Buka kebijakan privasi
              },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: ResikaPageHeader(
                title        : 'Daftar',
                onBackPressed: () => Navigator.of(context).pop(),
                trailing     : ResikaHelpButton(
                  onPressed: () {
                    // Buka bantuan
                  },
                ),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // ── Judul ─────────────────────────────────────────────
                    const Text(
                      'Buat Akun Baru',
                      style: TextStyle(
                        fontSize  : 22,
                        fontWeight: FontWeight.bold,
                        color     : Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Lengkapi data berikut untuk mendaftarkan akun Anda.',
                      style: TextStyle(
                        fontSize: 13,
                        color   : Color(0xFF888888),
                        height  : 1.4,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ── Nomor Telepon ──────────────────────────────────────
                    const Text(
                      'Nomor Telepon',
                      style: TextStyle(
                        fontSize  : 13,
                        fontWeight: FontWeight.w600,
                        color     : Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 6),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildCountryCode(),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ResikaTextField(
                            label      : '',
                            hintText   : '8123456789',
                            controller : _phoneController,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),

                    if (_submitted && !_isPhoneValid) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Nomor telepon wajib diisi (min. 10 digit).',
                        style: TextStyle(
                          fontSize: 12,
                          color   : Colors.red,
                          height  : 1.4,
                        ),
                      ),
                    ] else if (_phoneErrorMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _phoneErrorMessage!,
                        style: const TextStyle(
                          fontSize: 12,
                          color   : Colors.red,
                          height  : 1.4,
                        ),
                      ),
                    ],

                    const SizedBox(height: 10),

                    GestureDetector(
                      onTap: () {
                        // Buka bantuan
                      },
                      child: const Text(
                        'Ada kendala dengan nomor telepon?',
                        style: TextStyle(
                          fontSize  : 12,
                          color     : _kAccentBlue,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ── Email ──────────────────────────────────────────────
                    ResikaTextField(
                      label        : 'Email',
                      hintText     : 'example@mail.com',
                      controller   : _emailController,
                      keyboardType : TextInputType.emailAddress,
                    ),

                    if (_submitted && !_isEmailValid) ...[
                      const SizedBox(height: 8),
                      Text(
                        _emailController.text.isEmpty
                            ? 'Email wajib diisi.'
                            : 'Format email tidak valid.',
                        style: const TextStyle(
                          fontSize: 12,
                          color   : Colors.red,
                          height  : 1.4,
                        ),
                      ),
                    ] else if (_emailErrorMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _emailErrorMessage!,
                        style: const TextStyle(
                          fontSize: 12,
                          color   : Colors.red,
                          height  : 1.4,
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // ── Kata Sandi ─────────────────────────────────────────
                    _buildPasswordField(
                      label   : 'Kata Sandi',
                      hintText: 'Min. 8 karakter',
                      controller: _passwordController,
                      obscure : _obscurePassword,
                      onToggle: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),

                    if (_submitted && !_isPasswordValid) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Password harus minimal 8 karakter.',
                        style: TextStyle(
                          fontSize: 12,
                          color   : Colors.red,
                          height  : 1.4,
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // ── Konfirmasi Kata Sandi ──────────────────────────────
                    _buildPasswordField(
                      label   : 'Konfirmasi Kata Sandi',
                      hintText: 'Ulangi kata sandi',
                      controller: _confirmController,
                      obscure : _obscureConfirm,
                      onToggle: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),

                    if (_submitted && !_isConfirmValid) ...[
                      const SizedBox(height: 8),
                      Text(
                        _confirmController.text.isEmpty
                            ? 'Konfirmasi kata sandi wajib diisi.'
                            : 'Kata sandi tidak cocok.',
                        style: const TextStyle(
                          fontSize: 12,
                          color   : Colors.red,
                          height  : 1.4,
                        ),
                      ),
                    ],

                    // ── Error dari Firestore ───────────────────────────────
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(
                          fontSize: 12,
                          color   : Colors.red,
                          height  : 1.4,
                        ),
                      ),
                    ],

                    const SizedBox(height: 32),

                    // ── Disclaimer ─────────────────────────────────────────
                    _buildDisclaimerText(),
                    const SizedBox(height: 16),

                    // ── Tombol Lanjutkan ───────────────────────────────────
                    _isLoading
                        ? const Center(
                            child: SizedBox(
                              width : 28,
                              height: 28,
                              child : CircularProgressIndicator(strokeWidth: 2.5),
                            ),
                          )
                        : GradientContinueButton(
                            label    : 'Lanjutkan',
                            isEnabled: true,
                            onPressed: _onContinue,
                          ),

                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
