import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/resika_help_button.dart';
import '../widgets/resika_page_header.dart';
import 'sign_up_email_screen.dart';

// Token warna konsisten dengan palet desain
const Color _kAccentBlue = Color(0xFF5DA1D2);

// Layar verifikasi kode OTP pendaftaran pengguna
class SignUpOtpScreen extends StatefulWidget {
  const SignUpOtpScreen({
    super.key,
    required this.phoneNumber,
    required this.generatedOtp,
  });

  final String phoneNumber;
  final String generatedOtp;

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

  // Memulai timer hitung mundur masa berlaku kode OTP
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

  // Menangani input digit OTP dan memindahkan fokus otomatis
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

  // Menangani tombol backspace pada keyboard
  void _onKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
    }
  }

  // Memvalidasi kesesuaian kode OTP yang dimasukkan
  void _verifyOtp(String entered) {
    if (entered == _currentOtp) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SignUpEmailScreen(
            phoneNumber: widget.phoneNumber,
          ),
        ),
      );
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

  // Mengirim ulang kode OTP baru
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

  // Build helpers.

  // Build kotak input satu digit.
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
                    // TODO: Open help / FAQ
                  },
                ),
              ),

              const SizedBox(height: 20),

              // Judul.
              const Text(
                'Kode OTP Terkirim!!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 8),

              // Pesan dengan nomor telepon.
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

              // Tampilan OTP simulasi.
              Text(
                'Kode OTP simulasi (untuk testing): $_currentOtp',
                style: const TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: Color(0xFFAAAAAA),
                ),
              ),

              const SizedBox(height: 32),

              // Kotak isian OTP.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  _otpLength,
                  (i) => _buildDigitBox(i),
                ),
              ),

              // Pesan error.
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

              // Tombol kirim ulang (resend).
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
