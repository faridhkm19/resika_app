import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_help_button.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';
import 'sign_up_password_screen.dart';

// Halaman pendaftaran email
class SignUpEmailScreen extends StatefulWidget {
  const SignUpEmailScreen({
    super.key,
    required this.phoneNumber,
  });

  final String phoneNumber;

  @override
  State<SignUpEmailScreen> createState() => _SignUpEmailScreenState();
}

class _SignUpEmailScreenState extends State<SignUpEmailScreen> {
  final TextEditingController _emailController = TextEditingController();

  bool _isLoading = false;
  bool _submitted = false;
  String? _errorMessage;

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  bool get _isEmailValid =>
      _emailController.text.isNotEmpty &&
      _emailRegex.hasMatch(_emailController.text.trim());

  // Validasi email dan lanjut ke password
  Future<void> _onSave() async {
    setState(() => _submitted = true);
    if (!_isEmailValid || _isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final String email = _emailController.text.trim();

    try {
      // Cek ketersediaan email di Firestore
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (!mounted) return;

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              'Email sudah terdaftar, silakan gunakan email lain atau login.';
        });
        return;
      }
    } catch (e) {
      debugPrint('Firestore email check failed: $e');
    }

    if (!mounted) return;

    setState(() => _isLoading = false);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SignUpPasswordScreen(
          phoneNumber: widget.phoneNumber,
          email: email,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _emailController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _emailController.dispose();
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
              ResikaPageHeader(
                title: 'Daftar',
                onBackPressed: () => Navigator.of(context).pop(),
                trailing: ResikaHelpButton(
                  onPressed: () {
                    // Pilih bahasa
                  },
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Registrasi Email',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 8),

              const Text(
                'Masukkan dan daftarkan alamat Email Anda!',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Color(0xFF888888),
                ),
              ),

              const SizedBox(height: 28),

              ResikaTextField(
                label: 'Email',
                hintText: 'example@mail.com',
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

              _isLoading
                  ? const Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    )
                  : GradientContinueButton(
                      label: 'Simpan',
                      isEnabled: true,
                      onPressed: _onSave,
                    ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

