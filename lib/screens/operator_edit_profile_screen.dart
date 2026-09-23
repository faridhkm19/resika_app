import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';

const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

class OperatorEditProfileScreen extends StatefulWidget {
  const OperatorEditProfileScreen({super.key});

  @override
  State<OperatorEditProfileScreen> createState() =>
      _OperatorEditProfileScreenState();
}

class _OperatorEditProfileScreenState
    extends State<OperatorEditProfileScreen> {
  final _fullNameController = TextEditingController();
  final _phoneController    = TextEditingController();

  bool _isLoading  = false;
  bool _isFetching = true;
  bool _submitted  = false;
  String? _errorMessage;

  bool get _isFormValid =>
      _fullNameController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _fullNameController.addListener(() => setState(() {}));
    _phoneController.addListener(() => setState(() {}));
    _fetchData();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) { setState(() => _isFetching = false); return; }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!mounted) return;
      final data = doc.data() ?? {};
      _fullNameController.text = (data['full_name'] as String?) ?? '';
      _phoneController.text    = (data['phone_number'] as String?) ?? '';
    } catch (_) {}
    if (mounted) setState(() => _isFetching = false);
  }

  Future<void> _saveProfile() async {
    setState(() => _submitted = true);
    if (!_isFormValid || _isLoading) return;
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('Pengguna tidak ditemukan');

      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'full_name'    : _fullNameController.text.trim(),
        'phone_number' : _phoneController.text.trim(),
        'updated_at'   : FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Profil berhasil diperbarui!'),
            backgroundColor: _kGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _errorMessage = 'Gagal menyimpan: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
                title: 'Informasi Akun',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),

            Expanded(
              child: _isFetching
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Avatar operator (hanya tampil, tidak bisa diubah dari sini)
                          _buildAvatarSection(),
                          const SizedBox(height: 28),

                          // Form fields
                          const Text(
                            'Nama Lengkap',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF555555),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ResikaTextField(
                            hintText: 'Masukkan nama lengkap',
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

                          const Text(
                            'Nomor HP',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF555555),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ResikaTextField(
                            hintText: 'Contoh: 08123456789',
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                          ),
                          if (_submitted && _phoneController.text.trim().isEmpty) ...[
                            const SizedBox(height: 4),
                            const Text(
                              'Nomor HP wajib diisi.',
                              style: TextStyle(fontSize: 12, color: Colors.red),
                            ),
                          ],
                          const SizedBox(height: 16),

                          // Email (read-only)
                          const Text(
                            'Email',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF555555),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              FirebaseAuth.instance.currentUser?.email ?? '-',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.black45,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Text(
                              'Email tidak dapat diubah melalui aplikasi',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.black38),
                            ),
                          ),

                          if (_errorMessage != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _errorMessage!,
                              style: const TextStyle(
                                  color: Color(0xFFE57373), fontSize: 12),
                            ),
                          ],

                          const SizedBox(height: 32),

                          // Tombol simpan
                          GradientContinueButton(
                            label: 'Simpan Perubahan',
                            isEnabled: !_isLoading,
                            onPressed: _saveProfile,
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

  Widget _buildAvatarSection() {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser?.uid)
          .get(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() as Map<String, dynamic>? ?? {};
        final photoUrl = (data['profile_photo_url'] as String?) ?? '';
        final fullName = (data['full_name'] as String?) ?? 'Operator';

        return Center(
          child: Column(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _kBlue.withValues(alpha: 0.4),
                    width: 3,
                  ),
                ),
                child: ClipOval(
                  child: photoUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: photoUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => Container(
                            color: Colors.grey.shade100,
                            child: const Icon(Icons.person,
                                color: Colors.black38, size: 36),
                          ),
                          errorWidget: (_, _, _) => Container(
                            color: Colors.grey.shade100,
                            child: const Icon(Icons.person,
                                color: Colors.black38, size: 36),
                          ),
                        )
                      : Container(
                          color: Colors.grey.shade100,
                          child: const Icon(Icons.person,
                              color: Colors.black38, size: 36),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                fullName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 2),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: _kBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Operator',
                  style: TextStyle(
                    fontSize: 11,
                    color: _kBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
