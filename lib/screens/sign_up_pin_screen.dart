import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/resika_page_header.dart';
import 'verify_success_screen.dart';

// Token warna konsisten dengan Design System
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Layar pembuatan PIN 6 digit saat proses Sign Up
// Menggunakan single-screen dua langkah (AnimatedSwitcher) bukan dua screen terpisah:
//   Langkah 1: pengguna membuat PIN baru
//   Langkah 2: pengguna mengonfirmasi PIN yang sama
// PIN di-hash dengan SHA-256 sebelum disimpan ke Firestore field pin_hash
class SignUpPinScreen extends StatefulWidget {
  const SignUpPinScreen({super.key});

  @override
  State<SignUpPinScreen> createState() => _SignUpPinScreenState();
}

class _SignUpPinScreenState extends State<SignUpPinScreen> {
  // PIN yang sedang diketik di langkah aktif
  String _currentInput = '';

  // PIN yang dibuat di langkah 1, disimpan sementara untuk dicocokkan di langkah 2
  String _firstPin = '';

  // 1 = buat PIN, 2 = konfirmasi PIN
  int _step = 1;

  bool   _isLoading = false;
  bool   _hasError  = false;
  String _errorMsg  = '';

  // ─── Logika Input ──────────────────────────────────────────────────────────

  void _onDigitPressed(String digit) {
    if (_currentInput.length >= 6 || _isLoading) return;
    setState(() {
      _hasError     = false;
      _currentInput += digit;
    });
    if (_currentInput.length == 6) {
      Future.delayed(const Duration(milliseconds: 200), _onPinComplete);
    }
  }

  void _onDeletePressed() {
    if (_currentInput.isEmpty || _isLoading) return;
    setState(() {
      _hasError     = false;
      _currentInput = _currentInput.substring(0, _currentInput.length - 1);
    });
  }

  void _onPinComplete() {
    if (_step == 1) {
      _firstPin = _currentInput;
      setState(() {
        _step         = 2;
        _currentInput = '';
        _hasError     = false;
      });
    } else {
      if (_currentInput == _firstPin) {
        _savePinAndContinue();
      } else {
        setState(() {
          _hasError     = true;
          _errorMsg     = 'PIN tidak cocok. Coba lagi.';
          _currentInput = '';
        });
      }
    }
  }

  void _onBackToStep1() {
    setState(() {
      _step         = 1;
      _firstPin     = '';
      _currentInput = '';
      _hasError     = false;
    });
  }

  // ─── Hash & Simpan ─────────────────────────────────────────────────────────

  String _hashPin(String pin) {
    final bytes  = utf8.encode(pin);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> _savePinAndContinue() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('User session tidak ditemukan.');

      final pinHash = _hashPin(_currentInput);

      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'pin_hash'  : pinHash,
        'updated_at': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      setState(() => _isLoading = false);

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const VerifySuccessScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      debugPrint('SignUpPinScreen: gagal simpan PIN -- $e');
      setState(() {
        _isLoading    = false;
        _hasError     = true;
        _errorMsg     = 'Gagal menyimpan PIN. Silakan coba lagi.';
        _currentInput = '';
      });
    }
  }

  // ─── Build ────────────────────────────────────────────────────────────────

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
                onBackPressed: _step == 2
                    ? _onBackToStep1
                    : () => Navigator.of(context).pop(),
              ),

              const SizedBox(height: 20),

              AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.08, 0.0),
                      end  : Offset.zero,
                    ).animate(CurvedAnimation(
                      parent: animation,
                      curve : Curves.easeOutCubic,
                    )),
                    child: child,
                  ),
                ),
                child: _step == 1
                    ? _StepLabel(
                        key     : const ValueKey('step1'),
                        title   : 'Buat PIN 6 Digit',
                        subtitle: 'PIN digunakan untuk mengotorisasi transaksi ResiCoin dan fitur keamanan akun.',
                      )
                    : _StepLabel(
                        key     : const ValueKey('step2'),
                        title   : 'Konfirmasi PIN Anda',
                        subtitle: 'Masukkan ulang PIN yang sama untuk memastikan tidak ada kesalahan ketik.',
                      ),
              ),

              const SizedBox(height: 40),

              _PinBoxRow(filledCount: _currentInput.length, hasError: _hasError),

              AnimatedOpacity(
                opacity : _hasError ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Center(
                    child: Text(
                      _errorMsg,
                      style: const TextStyle(
                        fontSize  : 13,
                        color     : Color(0xFFE57373),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),

              const Spacer(),

              if (_isLoading)
                const Center(
                  child: SizedBox(
                    width : 28,
                    height: 28,
                    child : CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                )
              else
                _NumPad(onDigit: _onDigitPressed, onDelete: _onDeletePressed),

              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── _StepLabel ───────────────────────────────────────────────────────────────

class _StepLabel extends StatelessWidget {
  const _StepLabel({super.key, required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF888888)),
        ),
      ],
    );
  }
}

// ─── _PinBoxRow ───────────────────────────────────────────────────────────────

class _PinBoxRow extends StatelessWidget {
  const _PinBoxRow({required this.filledCount, required this.hasError});
  final int  filledCount;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (i) {
        final isFilled = i < filledCount;
        final isActive = i == filledCount;

        Color borderColor;
        Color fillColor;

        if (hasError) {
          borderColor = const Color(0xFFE57373);
          fillColor   = isFilled ? const Color(0xFFE57373) : Colors.transparent;
        } else if (isFilled) {
          borderColor = _kBlue;
          fillColor   = _kBlue;
        } else if (isActive) {
          borderColor = _kBlue;
          fillColor   = Colors.transparent;
        } else {
          borderColor = const Color(0xFFE8E8E8);
          fillColor   = Colors.transparent;
        }

        return AnimatedContainer(
          duration : const Duration(milliseconds: 150),
          margin   : const EdgeInsets.symmetric(horizontal: 6),
          width    : 40,
          height   : 48,
          decoration: BoxDecoration(
            color        : fillColor,
            borderRadius : BorderRadius.circular(10),
            border       : Border.all(color: borderColor, width: 1.8),
            boxShadow    : isFilled && !hasError
                ? [BoxShadow(color: _kBlue.withValues(alpha: 0.20), blurRadius: 8, offset: const Offset(0, 3))]
                : null,
          ),
          child: isFilled
              ? const Center(
                  child: SizedBox(
                    width : 10,
                    height: 10,
                    child : DecoratedBox(
                      decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    ),
                  ),
                )
              : null,
        );
      }),
    );
  }
}

// ─── _NumPad ──────────────────────────────────────────────────────────────────

class _NumPad extends StatelessWidget {
  const _NumPad({required this.onDigit, required this.onDelete});
  final void Function(String) onDigit;
  final VoidCallback           onDelete;

  static const List<List<String>> _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['', '0', 'DEL'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _rows.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: row.map((key) {
              if (key.isEmpty)  return const SizedBox(width: 80, height: 64);
              if (key == 'DEL') return _NumKey(isDelete: true, onTap: onDelete);
              return _NumKey(label: key, onTap: () => onDigit(key));
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}

// ─── _NumKey ──────────────────────────────────────────────────────────────────

class _NumKey extends StatelessWidget {
  const _NumKey({this.label, this.isDelete = false, required this.onTap});
  final String?      label;
  final bool         isDelete;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width : 80,
      height: 64,
      child: Material(
        color       : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius  : BorderRadius.circular(12),
          splashColor   : _kBlue.withValues(alpha: 0.12),
          highlightColor: _kGreen.withValues(alpha: 0.06),
          onTap         : onTap,
          child: Center(
            child: isDelete
                ? const Icon(Icons.backspace_outlined, size: 22, color: Color(0xFF3A3A3A))
                : Text(
                    label!,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w500, color: Color(0xFF1A1A1A)),
                  ),
          ),
        ),
      ),
    );
  }
}
