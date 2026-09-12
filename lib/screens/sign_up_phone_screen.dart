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

// Halaman pendaftaran nomor telepon
class SignUpPhoneScreen extends StatefulWidget {
  const SignUpPhoneScreen({super.key});

  @override
  State<SignUpPhoneScreen> createState() => _SignUpPhoneScreenState();
}

class _SignUpPhoneScreenState extends State<SignUpPhoneScreen> {
  final TextEditingController _phoneController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  // Validasi nomor telepon
  bool get _isPhoneValid =>
      _phoneController.text.replaceAll(RegExp(r'\D'), '').length >= 10;

  // Validasi nomor dan kirim kode OTP
  Future<void> _onContinue() async {
    if (!_isPhoneValid || _isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final String rawPhone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    final String fullPhone = '+62$rawPhone';

    try {
      // Cek pendaftaran nomor di Firestore
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('phone_number', isEqualTo: fullPhone)
          .limit(1)
          .get();

      if (!mounted) return;

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              'Nomor telepon sudah terdaftar, silakan gunakan nomor lain atau login.';
        });
        return;
      }
    } catch (e) {
      debugPrint('Firestore phone check failed: $e');
    }

    if (!mounted) return;

    // Buat kode OTP acak
    final String otp =
        (Random().nextInt(900000) + 100000).toString();

    setState(() => _isLoading = false);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SignUpOtpScreen(
          phoneNumber: fullPhone,
          generatedOtp: otp,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  // Kode negara telepon
  Widget _buildCountryCode() {
    return Container(
      height: 48,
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
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.keyboard_arrow_down,
              size: 18, color: Colors.grey.shade500),
        ],
      ),
    );
  }

  // Persetujuan syarat dan ketentuan
  Widget _buildDisclaimerText() {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: const TextStyle(
          fontSize: 12,
          height: 1.5,
          color: Color(0xFF888888),
        ),
        children: [
          const TextSpan(
              text: 'Dengan mendaftar atau masuk, Anda menyetujui '),
          TextSpan(
            text: 'Syarat Ketentuan',
            style: const TextStyle(
              color: _kAccentBlue,
              decoration: TextDecoration.underline,
              decorationColor: _kAccentBlue,
              fontWeight: FontWeight.w500,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () {
                // Buka syarat dan ketentuan
              },
          ),
          const TextSpan(text: ' dan '),
          TextSpan(
            text: 'Kebijakan Privasi',
            style: const TextStyle(
              color: _kAccentBlue,
              decoration: TextDecoration.underline,
              decorationColor: _kAccentBlue,
              fontWeight: FontWeight.w500,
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ResikaPageHeader(
                title: 'Daftar',
                onBackPressed: () => Navigator.of(context).pop(),
                trailing: ResikaHelpButton(
                  onPressed: () {
                    // Buka bantuan
                  },
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Buat Akun Baru',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 8),

              const Text(
                'Masukkan dan daftarkan nomor telepon Anda!',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Color(0xFF888888),
                ),
              ),

              const SizedBox(height: 28),

              const Text(
                'Nomor Telepon',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 6),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _buildCountryCode(),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ResikaTextField(
                      label: '',
                      hintText: '8123456789',
                      controller: _phoneController,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),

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

              const SizedBox(height: 10),

              GestureDetector(
                onTap: () {
                  // Buka bantuan
                },
                child: const Text(
                  'Ada kendala dengan nomor telepon?',
                  style: TextStyle(
                    fontSize: 12,
                    color: _kAccentBlue,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              const Spacer(),

              _buildDisclaimerText(),
              const SizedBox(height: 16),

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
                      isEnabled: _isPhoneValid,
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

