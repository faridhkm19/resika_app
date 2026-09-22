import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'help_center_screen.dart';
import 'my_vouchers_screen.dart';
import 'personal_info_screen.dart';
import 'recycling_screen.dart';

// Logika Level Daur Ulang
int _getLevel(int total) {
  if (total >= 21) return 5;
  if (total >= 16) return 4;
  if (total >= 11) return 3;
  if (total >= 6)  return 2;
  return 1;
}

String _getPlantEmoji(int level) {
  switch (level) {
    case 5:  return '🌳';
    case 4:  return '🌲';
    case 3:  return '🪴';
    case 2:  return '🌿';
    default: return '🌱';
  }
}

String _getPlantStage(int level) {
  switch (level) {
    case 5:  return 'Pohon Penuh';
    case 4:  return 'Tanaman Dewasa';
    case 3:  return 'Tanaman Muda';
    case 2:  return 'Tunas Muncul';
    default: return 'Biji Ditanam';
  }
}

// Warna dasar antarmuka
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Halaman profil akun pengguna
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _userData;
  bool _isFetching        = true;
  bool _isUploadingPhoto  = false;

  // Langganan data profil pengguna
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;

  @override
  void initState() {
    super.initState();
    _startUserStream();
  }

  // Pantau profil pengguna dari database
  void _startUserStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _isFetching = false);
      return;
    }
    _userSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen(
          (doc) {
            if (mounted) {
              setState(() {
                _userData   = doc.data();
                _isFetching = false;
              });
            }
          },
          onError: (e) {
            debugPrint('ProfileScreen: user stream error — $e');
            if (mounted) setState(() => _isFetching = false);
          },
        );
  }

  @override
  void dispose() {
    _userSub?.cancel();
    super.dispose();
  }

  // Tampilkan opsi sumber foto
  void _showPhotoSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Ubah Foto Profil',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 20),
                // Opsi: Ambil dari Galeri
                _buildPhotoSourceOption(
                  icon: Icons.photo_library_outlined,
                  label: 'Pilih dari Galeri',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickAndUploadPhoto(ImageSource.gallery);
                  },
                ),
                const SizedBox(height: 12),
                // Opsi: Ambil dari Kamera
                _buildPhotoSourceOption(
                  icon: Icons.camera_alt_outlined,
                  label: 'Ambil Foto dari Kamera',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickAndUploadPhoto(ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Satu baris opsi sumber foto di bottom sheet
  Widget _buildPhotoSourceOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_kBlue, _kGreen],
                ),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 14),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Mengambil foto lalu upload ke Supabase Storage dan update Firestore
  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    final XFile? file = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 800,
    );
    if (file == null || !mounted) return;

    setState(() => _isUploadingPhoto = true);

    try {
      final Uint8List bytes = await file.readAsBytes();
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('User tidak ditemukan');

      // Nama file unik per upload agar tidak perlu UPDATE policy di Supabase
      // Pola sama dengan pickup_waste_screen.dart yang sudah terbukti berjalan
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final String fileName = 'profile_${uid}_$timestamp.jpg';

      // Upload ke Supabase Storage bucket 'resika-photo' (INSERT saja, tanpa upsert)
      await Supabase.instance.client.storage
          .from('resika-photo')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );

      // Ambil URL publik foto yang baru diupload
      final String publicUrl = Supabase.instance.client.storage
          .from('resika-photo')
          .getPublicUrl(fileName);

      // Simpan URL foto ke Firestore users/{uid}
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({'profile_photo_url': publicUrl}, SetOptions(merge: true));

      // Realtime stream otomatis memperbarui tampilan — tidak perlu setState manual
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Foto profil berhasil diperbarui!'),
            backgroundColor: const Color(0xFF66B054),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      debugPrint('ProfileScreen: upload foto gagal — $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengupload foto: $e'),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  // Menampilkan dialog "Segera Hadir" untuk fitur yang belum tersedia
  void _showComingSoon(String featureName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_kBlue, _kGreen],
                ),
              ),
              child: const Icon(Icons.access_time_rounded,
                  color: Colors.white, size: 28),
            ),
            const SizedBox(height: 14),
            Text(
              featureName,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Fitur ini sedang dalam pengembangan.\nSegera hadir untuk Anda!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF888888),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_kBlue, _kGreen],
                  ),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    'Oke, Mengerti',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Konfirmasi sebelum keluar dari akun
  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFEDED),
                border: Border.all(
                    color: const Color(0xFFE53935).withValues(alpha: 0.3)),
              ),
              child: const Icon(Icons.logout_rounded,
                  color: Color(0xFFE53935), size: 26),
            ),
            const SizedBox(height: 14),
            const Text(
              'Keluar dari Akun?',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Anda akan keluar dari akun Resika Anda.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF888888),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFDDDDDD)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Batal',
                      style: TextStyle(
                        color: Color(0xFF555555),
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      await FirebaseAuth.instance.signOut();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Keluar',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: Column(
        children: [
          // Header gradasi dengan judul "Profil"
          _buildHeader(),

          // Konten scrollable
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 100),
              child: Column(
                children: [
                  const SizedBox(height: 24),

                  // Foto profil + nama pengguna
                  _buildProfilePhotoSection(),

                  const SizedBox(height: 28),

                  // Daftar menu fitur
                  _buildMenuSection(),

                  const SizedBox(height: 24),

                  // Tombol keluar
                  _buildLogoutButton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Header gradasi dengan judul
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [_kBlue, _kGreen],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: const [
              Center(
                child: Text(
                  'Profile',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Bagian foto profil dan nama pengguna
  Widget _buildProfilePhotoSection() {
    final photoUrl = _userData?['profile_photo_url'] as String?;
    final fullName = (_userData?['full_name'] as String?)?.trim();
    final displayName =
        (fullName != null && fullName.isNotEmpty) ? fullName : 'Pengguna';

    // Kalkulasi Level
    final breakdown = (_userData?['recycling_breakdown'] as Map<String, dynamic>?) ?? {};
    final total = breakdown.values.fold<int>(
      0, (sum, v) => sum + ((v as num?)?.toInt() ?? 0),
    );
    final level = _getLevel(total);

    return Column(
      children: [
        // Foto profil dengan overlay tombol edit
        Stack(
          children: [
            // Avatar
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3)
              ),
              child: ClipOval(
                child: _isFetching
                    ? Container(
                        color: const Color(0xFFD0E8F5),
                        child: const Center(
                          child: SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(_kBlue),
                            ),
                          ),
                        ),
                      )
                    : (photoUrl != null && photoUrl.isNotEmpty)
                        ? Image.network(
                            photoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => _defaultAvatar(),
                          )
                        : _defaultAvatar(),
              ),
            ),

            // Tombol edit foto — buka pilihan galeri / kamera
            Positioned(
              bottom: 2,
              right: 2,
              child: GestureDetector(
                onTap: _isUploadingPhoto ? null : _showPhotoSourceSheet,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_kBlue, _kGreen],
                    ),
                  ),
                  child: _isUploadingPhoto
                      ? const Padding(
                          padding: EdgeInsets.all(6),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.edit_rounded,
                          color: Colors.white, size: 14),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Nama pengguna
        _isFetching
            ? Container(
                width: 140,
                height: 20,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDDDDD),
                  borderRadius: BorderRadius.circular(6),
                ),
              )
            : Text(
                displayName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                  letterSpacing: 0.1,
                ),
              ),

        const SizedBox(height: 20),

        if (!_isFetching)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RecyclingScreen()),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_kBlue, _kGreen],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        _getPlantEmoji(level),
                        style: const TextStyle(fontSize: 22),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Level $level: ${_getPlantStage(level)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$total Barang Didaur Ulang',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Avatar default saat foto belum ada
  Widget _defaultAvatar() {
    return Container(
      color: const Color(0xFFD0E8F5),
      child: const Icon(Icons.person, color: _kBlue, size: 52),
    );
  }

  // Bagian daftar menu profil
  Widget _buildMenuSection() {
    final menuItems = [
      _ProfileMenuItem(
        icon: Icons.person_outline_rounded,
        label: 'Informasi Pribadi',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PersonalInfoScreen()),
        ),
      ),
      _ProfileMenuItem(
        icon: Icons.discount_outlined,
        label: 'Voucher Saya',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MyVouchersScreen()),
        ),
      ),
      _ProfileMenuItem(
        icon: Icons.help_outline_rounded,
        label: 'Pusat Bantuan',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const HelpCenterScreen()),
        ),
      ),
      _ProfileMenuItem(
        icon: Icons.settings_outlined,
        label: 'Pengaturan',
        onTap: () => _showComingSoon('Pengaturan'),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: List.generate(menuItems.length, (index) {
            final item = menuItems[index];
            final isLast = index == menuItems.length - 1;
            return _buildMenuItem(item, isLast: isLast);
          }),
        ),
      ),
    );
  }

  // Satu baris item menu
  Widget _buildMenuItem(_ProfileMenuItem item, {required bool isLast}) {
    return Column(
      children: [
        InkWell(
          onTap: item.onTap,
          borderRadius: isLast
              ? const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                )
              : null,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                // Ikon item dengan latar lingkaran tipis
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(item.icon, color: _kBlue, size: 20),
                ),
                const SizedBox(width: 14),

                // Label
                Expanded(
                  child: Text(
                    item.label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                ),

                // Panah kanan
                const Icon(Icons.chevron_right_rounded,
                    color: Color(0xFFBBBBBB), size: 22),
              ],
            ),
          ),
        ),
        if (!isLast)
          const Divider(
            height: 1,
            indent: 70,
            endIndent: 18,
            color: Color(0xFFF0F0F0),
          ),
      ],
    );
  }

  // Tombol keluar berwarna merah
  Widget _buildLogoutButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _confirmLogout,
          icon: const Icon(Icons.logout_rounded,
              color: Color(0xFFE53935), size: 20),
          label: const Text(
            'Keluar',
            style: TextStyle(
              color: Color(0xFFE53935),
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFFE53935), width: 1.5),
            backgroundColor: const Color(0xFFFFEDED),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
        ),
      ),
    );
  }
}

// Model data item menu profil
class _ProfileMenuItem {
  const _ProfileMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}
