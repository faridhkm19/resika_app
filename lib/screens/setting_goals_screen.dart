import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_selectable_option.dart';
import 'complete_biodata_screen.dart';
import 'main_navigation_screen.dart';

// Layar pemilihan preferensi tujuan dan minat pengguna dalam menggunakan Resika
class SettingGoalsScreen extends StatefulWidget {
  const SettingGoalsScreen({super.key});

  @override
  State<SettingGoalsScreen> createState() => _SettingGoalsScreenState();
}

class _SettingGoalsScreenState extends State<SettingGoalsScreen> {
  static const String _labelEverything = 'Semuanya';

  static const List<_GoalOption> _options = [
    _GoalOption(
      icon: Icons.local_shipping,
      iconColor: Color(0xFF66B054),
      label: 'Jadwalkan Penjemputan Sampah',
    ),
    _GoalOption(
      icon: Icons.recycling,
      iconColor: Color(0xFF5DA1D2),
      label: 'Daur Ulang & Pilah Sampah',
    ),
    _GoalOption(
      icon: Icons.eco,
      iconColor: Color(0xFF4DB6AC),
      label: 'Kelola Sampah Lebih Baik',
    ),
    _GoalOption(
      icon: Icons.monetization_on,
      iconColor: Color(0xFFFFC107),
      label: 'Dapatkan Hadiah dari Sampah',
    ),
    _GoalOption(
      icon: Icons.check_circle,
      iconColor: Color(0xFF66B054),
      label: _labelEverything,
    ),
  ];

  bool _isEverythingActive = false;
  final Set<String> _selectedIndividual = {};

  bool _isLoading = false;
  String? _errorMessage;

  bool get _hasSelection =>
      _isEverythingActive || _selectedIndividual.isNotEmpty;

  // Menentukan status keterpilihan opsi tujuan
  bool _isSelected(String label) {
    if (_isEverythingActive) return true;
    return _selectedIndividual.contains(label);
  }

  // Menangani perubahan status pemilihan opsi tujuan
  void _onTap(String label) {
    setState(() {
      if (label == _labelEverything) {
        if (_isEverythingActive) {
          _isEverythingActive = false;
          _selectedIndividual.clear();
        } else {
          _isEverythingActive = true;
          _selectedIndividual.clear();
        }
      } else {
        if (_isEverythingActive) {
          _isEverythingActive = false;
          for (final opt in _options) {
            if (opt.label != _labelEverything && opt.label != label) {
              _selectedIndividual.add(opt.label);
            }
          }
        } else {
          if (_selectedIndividual.contains(label)) {
            _selectedIndividual.remove(label);
          } else {
            _selectedIndividual.add(label);
          }
        }
      }
    });
  }

  // Menyimpan preferensi tujuan pengguna ke Firestore
  Future<void> _onContinue() async {
    if (!_hasSelection || _isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('User not logged in');

      final List<String> goalsToSave = _isEverythingActive
          ? [_labelEverything]
          : _selectedIndividual.toList();

      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'goals_selected': goalsToSave,
        'updated_at'    : FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      // Bersihkan seluruh back-stack pendaftaran.

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
        (route) => false,
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal menyimpan goals: ${e.message}';
      });
    } catch (e) {
      if (!mounted) return;
      debugPrint('SettingGoalsScreen: save failed — $e');
      setState(() {
        _isLoading = false;
        _errorMessage = 'Terjadi kesalahan, silakan coba lagi.';
      });
    }
  }

  // Build tampilan.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      // Tombol tetap di bawah.

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: _isLoading
              ? const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                )
              : GradientContinueButton(
                  label: 'Lanjutkan',
                  isEnabled: _hasSelection,
                  onPressed: _onContinue,
                ),
        ),
      ),

      body: SafeArea(
        bottom: false,

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bagian atas halaman.

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: ResikaPageHeader(
                title: 'Lengkapi Profil',
                onBackPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => const CompleteBiodataScreen(),
                    ),
                  );
                },
              ),
            ),

            // Konten yang dapat di-scroll.

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Judul utama

                    const Text(
                      "Mari mulai dengan menentukan tujuan Anda",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A1A),
                        height: 1.3,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Daftar pilihan tujuan.

                    ...List.generate(_options.length, (i) {
                      final opt = _options[i];
                      return ResikaSelectableOption(
                        label: opt.label,
                        isSelected: _isSelected(opt.label),
                        onTap: () => _onTap(opt.label),
                      );
                    }),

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

// Kelas data privat untuk definisi opsi tujuan.

class _GoalOption {
  const _GoalOption({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
}
