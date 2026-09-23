import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/resika_help_button.dart';
import '../widgets/resika_page_header.dart';
import 'sign_up_pin_screen.dart';

// Warna utama halaman
const Color _kAccentBlue = Color(0xFF5DA1D2);

// Halaman verifikasi OTP
class SignUpOtpScreen extends StatefulWidget {
  const SignUpOtpScreen({
    super.key,
    required this.phoneNumber,
    required this.generatedOtp,
    required this.email,
    required this.password,
  });

  final String phoneNumber;
  final String generatedOtp;
  final String email;
  final String password;

  @override
  State<SignUpOtpScreen> createState() => _SignUpOtpScreenState();
}

class _SignUpOtpScreenState extends State<SignUpOtpScreen> {
  static const int _otpLength = 6;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  late int _secondsRemaining;
  Timer? _timer;

  late String _currentOtp;
  String? _errorMessage;
  bool   _isCreatingAccount = false;

  @override
  void initState() {
    super.initState();
    _currentOtp = widget.generatedOtp;
    _controllers =
        List.generate(_otpLength, (_) => TextEditingController());
    _focusNodes = List.generate(_otpLength, (_) => FocusNode());
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  // Timer hitung mundur OTP
  void _startCountdown() {
    _timer?.cancel();
    _secondsRemaining = 58;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsRemaining <= 0) {
        t.cancel();
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  String get _formattedTime {
    final int m = _secondsRemaining ~/ 60;
    final int s = _secondsRemaining % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  // Pindah fokus otomatis saat input digit
  void _onDigitChanged(int index, String value) {
    setState(() => _errorMessage = null);

    if (value.length == 1 && index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    }

    final String enteredOtp =
        _controllers.map((c) => c.text).join();
    if (enteredOtp.length == _otpLength) {
      _verifyOtp(enteredOtp);
    }
  }

  // Tangani hapus digit
  void _onKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
    }
  }

  // Verifikasi kesesuaian OTP dan buat akun Firebase
  void _verifyOtp(String entered) {
    if (entered == _currentOtp) {
      _createAccount();
    } else {
      setState(() {
        _errorMessage = 'Kode OTP salah, silakan coba lagi.';
      });
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes[0].requestFocus();
    }
  }

  // Buat akun Firebase setelah OTP berhasil diverifikasi
  Future<void> _createAccount() async {
    if (_isCreatingAccount) return;
    setState(() {
      _isCreatingAccount = true;
      _errorMessage      = null;
    });

    try {
      final UserCredential credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email   : widget.email,
        password: widget.password,
      );

      final String uid = credential.user!.uid;

      // Inisialisasi data awal pengguna di Firestore
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'full_name'           : '',
        'email'               : widget.email,
        'phone_number'        : widget.phoneNumber,
        'phone_verified'      : true,
        'role'                : 'resident',
        'created_at'          : FieldValue.serverTimestamp(),
        'updated_at'          : FieldValue.serverTimestamp(),
        'resicoin_balance'    : 0,
        'recycling_level'     : 1,
        'recycling_breakdown' : <String, dynamic>{},
      });

      if (!mounted) return;
      setState(() => _isCreatingAccount = false);

      // Lanjut ke pembuatan PIN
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
          message = 'Email sudah terdaftar, silakan gunakan email lain atau login.';
          break;
        case 'weak-password':
          message = 'Password terlalu lemah, gunakan minimal 8 karakter.';
          break;
        case 'invalid-email':
          message = 'Format email tidak valid.';
          break;
        case 'network-request-failed':
          message = 'Tidak ada koneksi internet, silakan periksa jaringan Anda.';
          break;
        default:
          message = 'Terjadi kesalahan: ${e.message}';
      }
      setState(() {
        _isCreatingAccount = false;
        _errorMessage      = message;
      });
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes[0].requestFocus();
    } catch (e) {
      if (!mounted) return;
      debugPrint('Account creation failed: $e');
      setState(() {
        _isCreatingAccount = false;
        _errorMessage      = 'Terjadi kesalahan, silakan coba lagi.';
      });
    }
  }

  // Kirim ulang kode OTP
  void _resendOtp() {
    final String newOtp =
        (Random().nextInt(900000) + 100000).toString();
    setState(() {
      _currentOtp = newOtp;
      _errorMessage = null;
    });
    for (final c in _controllers) {
      c.clear();
    }
    _focusNodes[0].requestFocus();
    _startCountdown();
  }

  // Tampilan kotak digit OTP
  Widget _buildDigitBox(int index) {
    final bool hasValue = _controllers[index].text.isNotEmpty;
    final Color borderColor =
        hasValue ? _kAccentBlue : Colors.grey.shade300;

    return SizedBox(
      width: 48,
      height: 56,
      child: KeyboardListener(
        focusNode: FocusNode(),
        onKeyEvent: (event) => _onKeyEvent(index, event),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor,
              width: hasValue ? 1.8 : 1.2,
            ),
            color: Colors.white,
          ),
          child: TextField(
            controller: _controllers[index],
            focusNode: _focusNodes[index],
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 1,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1A1A),
            ),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              counterText: '',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
            onChanged: (v) => _onDigitChanged(index, v),
          ),
        ),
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
                'Kode OTP Terkirim!!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 8),

              Text(
                "Kami telah mengirimkan kode OTP ke nomor "
                'telepon Anda: ${widget.phoneNumber}',
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Color(0xFF888888),
                ),
              ),

              const SizedBox(height: 6),

              Text(
                'Kode OTP simulasi (untuk testing): $_currentOtp',
                style: const TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: Color(0xFFAAAAAA),
                ),
              ),

              const SizedBox(height: 32),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  _otpLength,
                  (i) => _buildDigitBox(i),
                ),
              ),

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

              const SizedBox(height: 24),

              Center(
                child: _secondsRemaining > 0
                    ? RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF888888),
                          ),
                          children: [
                            const TextSpan(
                                text: "Belum menerima kode? "),
                            TextSpan(
                              text: _formattedTime,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                          ],
                        ),
                      )
                    : GestureDetector(
                        onTap: _resendOtp,
                        child: const Text(
                          'Kirim Ulang Kode',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _kAccentBlue,
                          ),
                        ),
                      ),
              ),

              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

