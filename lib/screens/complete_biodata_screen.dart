import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';
import 'pickup_address_map_screen.dart';
import 'setting_goals_screen.dart';
import 'verify_success_screen.dart';

const Color _kBlue = Color(0xFF5DA1D2);

// Halaman pengisian biodata pengguna
class CompleteBiodataScreen extends StatefulWidget {
  const CompleteBiodataScreen({super.key});

  @override
  State<CompleteBiodataScreen> createState() => _CompleteBiodataScreenState();
}

class _CompleteBiodataScreenState extends State<CompleteBiodataScreen> {
  final TextEditingController _fullNameController    = TextEditingController();
  final TextEditingController _genderController      = TextEditingController();
  final TextEditingController _dobController         = TextEditingController();
  final TextEditingController _ageController         = TextEditingController();
  final TextEditingController _phoneController       = TextEditingController();
  final TextEditingController _addressController     = TextEditingController();
  final TextEditingController _emailController       = TextEditingController();

  DateTime? _selectedDate;
  bool _isLoading    = false;
  bool _isFetching   = true;
  bool _submitted    = false;
  String? _errorMessage;

  // Validasi kelengkapan formulir
  bool get _isFormValid =>
      _fullNameController.text.trim().isNotEmpty &&
      _genderController.text.trim().isNotEmpty &&
      _dobController.text.isNotEmpty &&
      _addressController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    for (final c in [_fullNameController, _genderController, _addressController]) {
      c.addListener(_onFieldChanged);
    }
    _fetchUserData();
  }

  void _onFieldChanged() => setState(() {});

  @override
  void dispose() {
    for (final c in [
      _fullNameController, _genderController, _dobController,
      _ageController, _phoneController, _addressController, _emailController,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // Ambil data kontak pengguna dari Firestore
  Future<void> _fetchUserData() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!mounted) return;

      final data = doc.data();
      if (data != null) {
        _phoneController.text = (data['phone_number'] as String? ?? '');
        _emailController.text = (data['email'] as String? ?? '');
      }
    } catch (e) {
      debugPrint('CompleteBiodataScreen: failed to fetch user data — $e');
    } finally {
      if (mounted) setState(() => _isFetching = false);
    }
  }

  // Tampilkan dialog tanggal lahir
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime(now.year - 20, 1, 1),
      firstDate: DateTime(1920),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF5DA1D2),
              onPrimary: Colors.white,
              onSurface: Color(0xFF1A1A1A),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF5DA1D2),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;

        _dobController.text =
            '${picked.day.toString().padLeft(2, '0')}/'
            '${picked.month.toString().padLeft(2, '0')}/'
            '${picked.year}';

        // Hitung umur berdasarkan tanggal lahir
        final today = DateTime.now();
        int age = today.year - picked.year;
        if (today.month < picked.month ||
            (today.month == picked.month && today.day < picked.day)) {
          age--;
        }
        _ageController.text = age.toString();
      });
    }
  }

  // Tampilkan peta pemilihan alamat
  Future<void> _openAddressMapPicker() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => PickupAddressMapScreen(
          initialAddress: _addressController.text,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _addressController.text = result['address'] as String? ?? '';
      });
    }
  }

  // Simpan data biodata ke Firestore
  Future<void> _onContinue() async {
    setState(() => _submitted = true);
    if (!_isFormValid || _isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('User not logged in');

      final age = int.tryParse(_ageController.text) ?? 0;

      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'full_name'    : _fullNameController.text.trim(),
        'gender'       : _genderController.text.trim(),
        'date_of_birth': _selectedDate != null
            ? Timestamp.fromDate(_selectedDate!)
            : null,
        'age'          : age,
        'home_address' : _addressController.text.trim(),
        'updated_at'   : FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const SettingGoalsScreen()),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal menyimpan data: ${e.message}';
      });
    } catch (e) {
      if (!mounted) return;
      debugPrint('CompleteBiodataScreen: save failed — $e');
      setState(() {
        _isLoading = false;
        _errorMessage = 'Terjadi kesalahan, silakan coba lagi.';
      });
    }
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
                title: 'Lengkapi Profil',
                onBackPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => const VerifySuccessScreen(),
                    ),
                  );
                },
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lengkapi Biodata Anda',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 6),

                    const Text(
                      'Biodata Anda akan lebih aman bersama Resika',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF888888),
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(height: 28),

                    ResikaTextField(
                      label: 'Nama Lengkap',
                      hintText: 'Nama Lengkap',
                      controller: _fullNameController,
                    ),
                    if (_submitted && _fullNameController.text.trim().isEmpty) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Nama lengkap wajib diisi.',
                        style: TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ],
                    const SizedBox(height: 16),

                    _buildGenderField(),
                    if (_submitted && _genderController.text.trim().isEmpty) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Jenis kelamin wajib dipilih.',
                        style: TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ],
                    const SizedBox(height: 16),

                    ResikaTextField(
                      label: 'Tanggal Lahir',
                      hintText: 'Tanggal Lahir',
                      controller: _dobController,
                      readOnly: true,
                      onTap: _pickDate,
                    ),
                    if (_submitted && _dobController.text.isEmpty) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Tanggal lahir wajib diisi.',
                        style: TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ],
                    const SizedBox(height: 16),

                    ResikaTextField(
                      label: 'Usia',
                      hintText: 'Usia',
                      controller: _ageController,
                      readOnly: true,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),

                    _isFetching
                        ? _buildSkeletonField('Nomor Telepon')
                        : ResikaTextField(
                            label: 'Nomor Telepon',
                            hintText: 'Nomor Telepon',
                            controller: _phoneController,
                            readOnly: true,
                            keyboardType: TextInputType.phone,
                          ),
                    const SizedBox(height: 16),

                    GestureDetector(
                      onTap: _openAddressMapPicker,
                      child: AbsorbPointer(
                        child: ResikaTextField(
                          label: 'Alamat Rumah',
                          hintText: 'Ketuk untuk memilih alamat di peta',
                          controller: _addressController,
                          maxLines: 3,
                        ),
                      ),
                    ),
                    if (_submitted && _addressController.text.trim().isEmpty) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Alamat rumah wajib diisi.',
                        style: TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ],
                    const SizedBox(height: 16),

                    _isFetching
                        ? _buildSkeletonField('Email')
                        : ResikaTextField(
                            label: 'Email',
                            hintText: 'Email',
                            controller: _emailController,
                            readOnly: true,
                            keyboardType: TextInputType.emailAddress,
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

                    const SizedBox(height: 32),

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
                            isEnabled: true,
                            onPressed: _onContinue,
                          ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tampilan memuat data profil
  Widget _buildSkeletonField(String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 52,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300, width: 1.2),
            color: Colors.grey.shade100,
          ),
        ),
      ],
    );
  }

  // Pilihan jenis kelamin
  Widget _buildGenderField() {
    final options = ['Laki-laki', 'Perempuan', 'Tidak ingin memberi tahu'];
    final isSelected = options.contains(_genderController.text);

    final borderColor = _genderController.text.isNotEmpty
        ? _kBlue
        : Colors.grey.shade300;
    final borderWidth = _genderController.text.isNotEmpty ? 1.8 : 1.2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Jenis Kelamin',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: borderWidth),
            color: Colors.white,
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: isSelected ? _genderController.text : null,
              isExpanded: true,
              hint: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  'Pilih Jenis Kelamin',
                  style: TextStyle(fontSize: 14, color: Color(0xFFAAAAAA)),
                ),
              ),
              icon: const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(Icons.keyboard_arrow_down_rounded,
                    color: Color(0xFFAAAAAA)),
              ),
              borderRadius: BorderRadius.circular(12),
              items: options.map((option) {
                return DropdownMenuItem<String>(
                  value: option,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      option,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _genderController.text = val;
                  });
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}
