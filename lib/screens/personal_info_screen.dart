import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';
import 'pickup_address_map_screen.dart';

// Token warna konsisten dengan Design System
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Layar informasi pribadi — pengguna dapat melihat dan memperbarui data diri
class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  final TextEditingController _fullNameController  = TextEditingController();
  final TextEditingController _genderController    = TextEditingController();
  final TextEditingController _dobController       = TextEditingController();
  final TextEditingController _ageController       = TextEditingController();
  final TextEditingController _phoneController     = TextEditingController();
  final TextEditingController _addressController   = TextEditingController();
  final TextEditingController _emailController     = TextEditingController();

  DateTime? _selectedDate;
  bool _isLoading  = false;
  bool _isFetching = true;
  bool _hasChanges = false;
  String? _errorMessage;
  String? _successMessage;

  // Validasi input wajib yang bisa diubah
  bool get _isFormValid =>
      _fullNameController.text.trim().isNotEmpty &&
      _genderController.text.trim().isNotEmpty &&
      _dobController.text.isNotEmpty &&
      _addressController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    // Pantau perubahan field yang bisa diedit untuk mendeteksi ada perubahan
    for (final c in [_fullNameController, _genderController, _addressController]) {
      c.addListener(_onFieldChanged);
    }
    _fetchUserData();
  }

  void _onFieldChanged() => setState(() => _hasChanges = true);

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

  // Mengambil seluruh data profil pengguna dari Firestore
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
        _fullNameController.text  = (data['full_name']    as String? ?? '');
        _genderController.text    = (data['gender']       as String? ?? '');
        _phoneController.text     = (data['phone_number'] as String? ?? '');
        _addressController.text   = (data['home_address'] as String? ?? '');
        _emailController.text     = (data['email']        as String? ?? '');
        _ageController.text       = (data['age']?.toString() ?? '');

        // Restore tanggal lahir dari Firestore Timestamp
        final rawDob = data['date_of_birth'];
        if (rawDob is Timestamp) {
          _selectedDate = rawDob.toDate();
          final d = _selectedDate!;
          _dobController.text =
              '${d.day.toString().padLeft(2, '0')}/'
              '${d.month.toString().padLeft(2, '0')}/'
              '${d.year}';
        }
      }
    } catch (e) {
      debugPrint('PersonalInfoScreen: gagal mengambil data — $e');
    } finally {
      if (mounted) {
        setState(() {
          _isFetching  = false;
          _hasChanges  = false; // Reset setelah data dimuat
        });
      }
    }
  }

  // Membuka dialog pemilih tanggal lahir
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
              primary: _kBlue,
              onPrimary: Colors.white,
              onSurface: Color(0xFF1A1A1A),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: _kBlue),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _hasChanges   = true;

        _dobController.text =
            '${picked.day.toString().padLeft(2, '0')}/'
            '${picked.month.toString().padLeft(2, '0')}/'
            '${picked.year}';

        // Hitung usia otomatis berdasarkan tanggal lahir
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

  // Membuka peta untuk memilih alamat rumah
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
        _hasChanges = true;
      });
    }
  }

  // Menyimpan perubahan data ke Firestore
  Future<void> _onSave() async {
    if (!_isFormValid || _isLoading) return;

    setState(() {
      _isLoading      = true;
      _errorMessage   = null;
      _successMessage = null;
    });

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('User tidak ditemukan');

      final age = int.tryParse(_ageController.text) ?? 0;

      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'full_name'     : _fullNameController.text.trim(),
        'gender'        : _genderController.text.trim(),
        'date_of_birth' : _selectedDate != null
            ? Timestamp.fromDate(_selectedDate!)
            : null,
        'age'           : age,
        'home_address'  : _addressController.text.trim(),
        'updated_at'    : FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      setState(() {
        _isLoading      = false;
        _hasChanges     = false;
        _successMessage = 'Data berhasil diperbarui!';
      });

      // Tampilkan pesan sukses sebentar lalu kembali
      await Future.delayed(const Duration(seconds: 1, milliseconds: 500));
      if (mounted) Navigator.of(context).pop();

    } on FirebaseException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading    = false;
        _errorMessage = 'Gagal menyimpan data: ${e.message}';
      });
    } catch (e) {
      if (!mounted) return;
      debugPrint('PersonalInfoScreen: save failed — $e');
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
        child: Column(
          children: [
            // Header dengan tombol kembali dan judul
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: ResikaPageHeader(
                title: 'Informasi Pribadi',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),

            // Konten formulir scrollable
            Expanded(
              child: _isFetching
                  ? _buildLoadingState()
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Subjudul keterangan
                          _buildSubtitle(),

                          const SizedBox(height: 28),

                          // Field Nama Lengkap (dapat diubah)
                          ResikaTextField(
                            label: 'Nama Lengkap',
                            hintText: 'Nama Lengkap',
                            controller: _fullNameController,
                          ),
                          const SizedBox(height: 16),

                          // Field Jenis Kelamin (dapat diubah)
                          _buildGenderField(),
                          const SizedBox(height: 16),

                          // Field Tanggal Lahir (dapat diubah lewat date picker)
                          ResikaTextField(
                            label: 'Tanggal Lahir',
                            hintText: 'Tanggal Lahir',
                            controller: _dobController,
                            readOnly: true,
                            onTap: _pickDate,
                          ),
                          const SizedBox(height: 16),

                          // Field Usia (otomatis, read-only)
                          ResikaTextField(
                            label: 'Usia',
                            hintText: 'Terisi otomatis dari tanggal lahir',
                            controller: _ageController,
                            readOnly: true,
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 16),

                          // Field Nomor Telepon (read-only, terkait autentikasi)
                          _buildReadOnlyInfoField(
                            label: 'Nomor Telepon',
                            controller: _phoneController,
                            icon: Icons.lock_outline_rounded,
                            note: 'Tidak dapat diubah',
                          ),
                          const SizedBox(height: 16),

                          // Field Alamat Rumah (dapat diubah lewat peta)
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
                          const SizedBox(height: 4),
                          // Label keterangan alamat via peta
                          Row(
                            children: const [
                              Icon(Icons.map_outlined, size: 13, color: _kBlue),
                              SizedBox(width: 4),
                              Text(
                                'Ketuk untuk memilih lokasi di peta',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: _kBlue,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Field Email (read-only, terkait autentikasi)
                          _buildReadOnlyInfoField(
                            label: 'Email',
                            controller: _emailController,
                            icon: Icons.lock_outline_rounded,
                            note: 'Tidak dapat diubah',
                          ),

                          // Pesan error
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 12),
                            _buildStatusBanner(
                              message: _errorMessage!,
                              isSuccess: false,
                            ),
                          ],

                          // Pesan sukses
                          if (_successMessage != null) ...[
                            const SizedBox(height: 12),
                            _buildStatusBanner(
                              message: _successMessage!,
                              isSuccess: true,
                            ),
                          ],

                          const SizedBox(height: 32),

                          // Tombol simpan
                          _isLoading
                              ? const Center(
                                  child: SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(_kBlue),
                                    ),
                                  ),
                                )
                              : GradientContinueButton(
                                  label: 'Simpan Perubahan',
                                  isEnabled: _isFormValid && _hasChanges,
                                  onPressed: _onSave,
                                ),

                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // Skeleton loading state saat data sedang diambil dari Firestore
  Widget _buildLoadingState() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(6, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 100,
                  height: 13,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 52,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200, width: 1.2),
                    color: Colors.grey.shade100,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // Subjudul keterangan di bawah header
  Widget _buildSubtitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text(
          'Data Diri Saya',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A1A),
          ),
        ),
        SizedBox(height: 6),
        Text(
          'Perbarui data diri Anda agar informasi tetap akurat.',
          style: TextStyle(
            fontSize: 13,
            color: Color(0xFF888888),
            height: 1.4,
          ),
        ),
      ],
    );
  }

  // Dropdown pemilihan jenis kelamin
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
                    _hasChanges = true;
                  });
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  // Field read-only dengan ikon gembok dan keterangan
  Widget _buildReadOnlyInfoField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required String note,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 10, color: Colors.grey.shade500),
                  const SizedBox(width: 3),
                  Text(
                    note,
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey.shade500,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200, width: 1.2),
            color: Colors.grey.shade50,
          ),
          child: Text(
            controller.text.isNotEmpty ? controller.text : '—',
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF555555),
            ),
          ),
        ),
      ],
    );
  }

  // Banner pesan status (sukses / error)
  Widget _buildStatusBanner({required String message, required bool isSuccess}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isSuccess
            ? const Color(0xFFEAF7EA)
            : const Color(0xFFFFEDED),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isSuccess
              ? const Color(0xFF66B054).withValues(alpha: 0.4)
              : const Color(0xFFE53935).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isSuccess ? Icons.check_circle_outline_rounded : Icons.error_outline_rounded,
            color: isSuccess ? _kGreen : const Color(0xFFE53935),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                color: isSuccess ? _kGreen : const Color(0xFFE53935),
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
