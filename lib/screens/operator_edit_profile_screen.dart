import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/providers/auth_notifiers.dart';
import '../features/auth/providers/auth_providers.dart';
import '../widgets/gradient_continue_button.dart';
import '../widgets/loading_widgets.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';

const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

class OperatorEditProfileScreen extends ConsumerStatefulWidget {
  const OperatorEditProfileScreen({super.key});

  @override
  ConsumerState<OperatorEditProfileScreen> createState() =>
      _OperatorEditProfileScreenState();
}

class _OperatorEditProfileScreenState
    extends ConsumerState<OperatorEditProfileScreen> {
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
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Pre-populate form dengan data user yang sudah dimuat oleh currentUserProvider
    if (_isFetching) {
      final user = ref.read(currentUserProvider).valueOrNull;
      if (user != null) {
        _fullNameController.text = user.fullName;
        _phoneController.text    = user.phoneNumber;
        setState(() => _isFetching = false);
      } else {
        // Jika provider belum ada nilainya, pasang listener lewat addPostFrameCallback
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final u = ref.read(currentUserProvider).valueOrNull;
          if (mounted && u != null) {
            _fullNameController.text = u.fullName;
            _phoneController.text    = u.phoneNumber;
            setState(() => _isFetching = false);
          } else if (mounted) {
            setState(() => _isFetching = false);
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    setState(() => _submitted = true);
    if (!_isFormValid || _isLoading) return;
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      final uid = ref.read(currentUserProvider).valueOrNull?.id;
      if (uid == null) throw Exception('Pengguna tidak ditemukan');

      await ref.read(profileActionsProvider.notifier).updateProfile(uid, {
        'full_name'   : _fullNameController.text.trim(),
        'phone_number': _phoneController.text.trim(),
      });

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
                  ? SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Skeleton avatar
                          const Center(
                            child: SkeletonBox(
                              width: 90, height: 90, borderRadius: 45,
                            ),
                          ),
                          const SizedBox(height: 28),
                          // Skeleton 2 form fields
                          const SkeletonFormField(labelWidth: 100),
                          const SizedBox(height: 16),
                          const SkeletonFormField(labelWidth: 120),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildAvatarSection(),
                          const SizedBox(height: 28),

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
                              ref.watch(currentUserProvider).valueOrNull?.email ?? '-',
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
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.valueOrNull;
    final photoUrl = user?.profilePhotoUrl ?? '';
    final fullName = user?.fullName.isNotEmpty == true ? user!.fullName : 'Operator';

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
  }
}
