import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_page_header.dart';

// Token warna konsisten dengan Design System
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Model data kategori barang daur ulang
class _RecyclingCategory {
  const _RecyclingCategory({
    required this.id,
    required this.label,
    required this.icon,
    required this.description,
  });
  final String   id;
  final String   label;
  final IconData icon;
  final String   description;
}

// Layar pelaporan kegiatan daur ulang
// Pengguna memilih kategori, menambahkan deskripsi opsional, dan mengunggah foto.
// Laporan disimpan ke Firestore collection recycling_reports dengan status pending.
// Operator memverifikasi di Firebase Console; jika disetujui, Cloud Function menambah ResiCoin.
class RecyclingScreen extends StatefulWidget {
  const RecyclingScreen({super.key});

  @override
  State<RecyclingScreen> createState() => _RecyclingScreenState();
}

class _RecyclingScreenState extends State<RecyclingScreen> {
  // Kategori yang dipilih pengguna
  String? _selectedCategoryId;

  // URL foto barang daur ulang setelah diunggah ke Supabase
  String? _photoUrl;

  // Deskripsi tambahan dari pengguna (opsional)
  final TextEditingController _descController = TextEditingController();

  bool _isUploadingPhoto = false;
  bool _isSubmitting     = false;

  // Daftar kategori daur ulang sesuai Database Schema field item_category
  static const List<_RecyclingCategory> _categories = [
    _RecyclingCategory(
      id         : 'Plastic',
      label      : 'Plastik',
      icon       : Icons.local_drink,
      description: 'Botol, kantong, wadah plastik',
    ),
    _RecyclingCategory(
      id         : 'Paper',
      label      : 'Kertas',
      icon       : Icons.description,
      description: 'Koran, majalah, kertas HVS',
    ),
    _RecyclingCategory(
      id         : 'Cardboard',
      label      : 'Kardus',
      icon       : Icons.inventory_2,
      description: 'Kotak kardus, karton tebal',
    ),
    _RecyclingCategory(
      id         : 'Glass',
      label      : 'Kaca',
      icon       : Icons.wine_bar,
      description: 'Botol kaca, toples, cermin',
    ),
    _RecyclingCategory(
      id         : 'Metal',
      label      : 'Logam',
      icon       : Icons.hardware,
      description: 'Kaleng aluminium, besi, tembaga',
    ),
    _RecyclingCategory(
      id         : 'Electronic',
      label      : 'Elektronik',
      icon       : Icons.electrical_services,
      description: 'HP, baterai, kabel, perangkat elektronik',
    ),
    _RecyclingCategory(
      id         : 'Textile',
      label      : 'Tekstil',
      icon       : Icons.checkroom,
      description: 'Pakaian bekas, kain, sepatu',
    ),
  ];

  // Form valid jika kategori dipilih dan foto sudah diunggah
  bool get _isFormValid => _selectedCategoryId != null && _photoUrl != null;

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  // ─── Upload Foto ke Supabase ────────────────────────────────────────────────

  Future<void> _pickAndUploadPhoto() async {
    final source = await _showImageSourceSheet();
    if (source == null) return;

    final XFile? file = await ImagePicker().pickImage(
      source      : source,
      imageQuality: 85,
    );
    if (file == null) return;

    setState(() => _isUploadingPhoto = true);

    try {
      final bytes     = await file.readAsBytes();
      final uid       = FirebaseAuth.instance.currentUser?.uid ?? 'anonymous';
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName  = 'recycling_${uid}_$timestamp.jpg';

      await Supabase.instance.client.storage
          .from('resika-photo')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );

      final publicUrl = Supabase.instance.client.storage
          .from('resika-photo')
          .getPublicUrl(fileName);

      setState(() => _photoUrl = publicUrl);
    } catch (e) {
      debugPrint('RecyclingScreen: upload foto gagal -- $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content        : const Text('Gagal mengupload foto. Periksa koneksi internet Anda.'),
            backgroundColor: Colors.red.shade600,
            behavior       : SnackBarBehavior.floating,
            shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  // Bottom sheet pilih sumber foto (kamera atau galeri)
  Future<ImageSource?> _showImageSourceSheet() async {
    return showModalBottomSheet<ImageSource>(
      context          : context,
      backgroundColor  : Colors.white,
      shape            : const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                margin    : const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
              ListTile(
                leading    : const Icon(Icons.camera_alt_outlined, color: Color(0xFF5DA1D2)),
                title      : const Text('Ambil dari Kamera', style: TextStyle(fontWeight: FontWeight.w500)),
                onTap      : () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading    : const Icon(Icons.photo_library_outlined, color: Color(0xFF5DA1D2)),
                title      : const Text('Pilih dari Galeri', style: TextStyle(fontWeight: FontWeight.w500)),
                onTap      : () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Kirim Laporan ke Firestore ─────────────────────────────────────────────

  // Menyimpan laporan daur ulang ke collection recycling_reports dengan status pending
  // Operator memverifikasi di Firebase Console; Cloud Function mengurus penambahan koin
  Future<void> _submitReport() async {
    if (!_isFormValid || _isSubmitting) return;
    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Sesi pengguna tidak ditemukan.');

      // Ambil nama lengkap dari Firestore untuk denormalisasi
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final userName = userDoc.data()?['full_name'] as String? ?? '';

      await FirebaseFirestore.instance.collection('recycling_reports').add({
        'user_id'            : user.uid,
        'user_name'          : userName,
        'item_category'      : _selectedCategoryId,
        'photo_url'          : _photoUrl,
        'description'        : _descController.text.trim(),
        'verification_status': 'pending',
        'verified_by'        : null,
        'coin_awarded'       : 0,
        'submitted_at'       : FieldValue.serverTimestamp(),
        'verified_at'        : null,
      });

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      _showSuccessSheet();
    } catch (e) {
      if (!mounted) return;
      debugPrint('RecyclingScreen: gagal kirim laporan -- $e');
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content        : const Text('Gagal mengirim laporan. Silakan coba lagi.'),
          backgroundColor: Colors.red.shade600,
          behavior       : SnackBarBehavior.floating,
          shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  // Bottom sheet konfirmasi setelah laporan berhasil dikirim
  void _showSuccessSheet() {
    showModalBottomSheet<void>(
      context          : context,
      isDismissible    : false,
      enableDrag       : false,
      backgroundColor  : Colors.white,
      shape            : const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                gradient    : const LinearGradient(colors: [_kBlue, _kGreen]),
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(Icons.check_rounded, color: Colors.white, size: 32),
            ),
            const SizedBox(height: 20),
            const Text(
              'Laporan Terkirim!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
            ),
            const SizedBox(height: 10),
            const Text(
              'Laporan daur ulang kamu sedang menunggu verifikasi oleh operator. '
              'ResiCoin akan ditambahkan ke saldo setelah laporan disetujui.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.6, color: Color(0xFF888888)),
            ),
            const SizedBox(height: 28),
            GradientContinueButton(
              label    : 'Kembali ke Beranda',
              isEnabled: true,
              onPressed: () {
                Navigator.of(context).pop(); // tutup sheet
                Navigator.of(context).pop(); // kembali ke HomeScreen
              },
            ),
          ],
        ),
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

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
                title        : 'Daur Ulang',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // ── Judul & Subjudul ──────────────────────────────────
                    const Text(
                      'Laporkan Daur Ulang',
                      style: TextStyle(
                        fontSize  : 22,
                        fontWeight: FontWeight.bold,
                        color     : Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Pilih kategori barang dan upload foto. Setelah diverifikasi, '
                      'ResiCoin akan otomatis ditambahkan ke saldo kamu.',
                      style: TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF888888)),
                    ),

                    const SizedBox(height: 28),

                    // ── Label Kategori ────────────────────────────────────
                    const Text(
                      'Kategori Barang',
                      style: TextStyle(
                        fontSize  : 15,
                        fontWeight: FontWeight.w700,
                        color     : Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── Grid Kategori ─────────────────────────────────────
                    GridView.count(
                      crossAxisCount   : 3,
                      shrinkWrap       : true,
                      physics          : const NeverScrollableScrollPhysics(),
                      mainAxisSpacing  : 12,
                      crossAxisSpacing : 12,
                      childAspectRatio : 0.88,
                      children: _categories.map((cat) => _CategoryCard(
                        category  : cat,
                        isSelected: _selectedCategoryId == cat.id,
                        onTap     : () => setState(() => _selectedCategoryId = cat.id),
                      )).toList(),
                    ),

                    const SizedBox(height: 28),

                    // ── Upload Foto ───────────────────────────────────────
                    const Text(
                      'Foto Barang',
                      style: TextStyle(
                        fontSize  : 15,
                        fontWeight: FontWeight.w700,
                        color     : Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Foto digunakan operator untuk memverifikasi laporan.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF888888)),
                    ),
                    const SizedBox(height: 12),

                    _PhotoUploadBox(
                      photoUrl       : _photoUrl,
                      isUploading    : _isUploadingPhoto,
                      onTap          : _pickAndUploadPhoto,
                      onRemove       : () => setState(() => _photoUrl = null),
                    ),

                    const SizedBox(height: 28),

                    // ── Deskripsi Opsional ────────────────────────────────
                    const Text(
                      'Catatan Tambahan (Opsional)',
                      style: TextStyle(
                        fontSize  : 15,
                        fontWeight: FontWeight.w700,
                        color     : Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller : _descController,
                      maxLines   : 3,
                      maxLength  : 200,
                      style      : const TextStyle(fontSize: 14, color: Color(0xFF1A1A1A)),
                      decoration : InputDecoration(
                        hintText     : 'Contoh: 5 botol plastik bekas minum',
                        hintStyle    : const TextStyle(fontSize: 14, color: Color(0xFFAAAAAA)),
                        filled       : true,
                        fillColor    : const Color(0xFFF8F8F8),
                        border       : OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide  : const BorderSide(color: Color(0xFFE8E8E8)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide  : const BorderSide(color: Color(0xFFE8E8E8)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide  : const BorderSide(color: _kBlue, width: 1.5),
                        ),
                        contentPadding: const EdgeInsets.all(14),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ── Tombol Kirim ──────────────────────────────────────
                    _isSubmitting
                        ? const Center(
                            child: SizedBox(
                              width : 28,
                              height: 28,
                              child : CircularProgressIndicator(strokeWidth: 2.5),
                            ),
                          )
                        : GradientContinueButton(
                            label    : 'Kirim Laporan',
                            isEnabled: _isFormValid,
                            onPressed: _submitReport,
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
}

// ─── _CategoryCard ────────────────────────────────────────────────────────────

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  final _RecyclingCategory category;
  final bool               isSelected;
  final VoidCallback        onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration : const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          gradient    : isSelected
              ? const LinearGradient(
                  colors: [_kBlue, _kGreen],
                  begin : Alignment.topLeft,
                  end   : Alignment.bottomRight,
                )
              : null,
          color       : isSelected ? null : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border      : Border.all(
            color: isSelected ? Colors.transparent : const Color(0xFFE8E8E8),
            width: 1.5,
          ),
          boxShadow   : isSelected
              ? [BoxShadow(color: _kBlue.withValues(alpha: 0.22), blurRadius: 10, offset: const Offset(0, 4))]
              : [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              category.icon,
              size : 28,
              color: isSelected ? Colors.white : const Color(0xFF5DA1D2),
            ),
            const SizedBox(height: 8),
            Text(
              category.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize  : 12,
                fontWeight: FontWeight.w600,
                color     : isSelected ? Colors.white : const Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                category.description,
                textAlign: TextAlign.center,
                maxLines : 2,
                overflow : TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9,
                  color   : isSelected ? Colors.white.withValues(alpha: 0.85) : const Color(0xFFAAAAAA),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── _PhotoUploadBox ──────────────────────────────────────────────────────────

class _PhotoUploadBox extends StatelessWidget {
  const _PhotoUploadBox({
    required this.photoUrl,
    required this.isUploading,
    required this.onTap,
    required this.onRemove,
  });

  final String?      photoUrl;
  final bool         isUploading;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    if (isUploading) {
      return Container(
        height    : 140,
        decoration: BoxDecoration(
          color       : const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(14),
          border      : Border.all(color: const Color(0xFFE8E8E8)),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(strokeWidth: 2.5),
              SizedBox(height: 12),
              Text('Mengupload foto...', style: TextStyle(fontSize: 13, color: Color(0xFF888888))),
            ],
          ),
        ),
      );
    }

    if (photoUrl != null) {
      // Tampilkan preview foto dengan tombol hapus
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(
              photoUrl!,
              height   : 180,
              width    : double.infinity,
              fit      : BoxFit.cover,
              errorBuilder: (_, e2, err) => Container(
                height    : 180,
                color     : const Color(0xFFF0F0F0),
                child: const Center(child: Icon(Icons.broken_image_outlined, color: Color(0xFFAAAAAA), size: 40)),
              ),
            ),
          ),
          Positioned(
            top  : 8,
            right: 8,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding   : const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color       : Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.close, color: Colors.white, size: 16),
              ),
            ),
          ),
        ],
      );
    }

    // Kotak upload kosong
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height    : 140,
        decoration: BoxDecoration(
          color       : const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(14),
          border      : Border.all(color: const Color(0xFFE8E8E8), width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding   : const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient    : const LinearGradient(colors: [_kBlue, _kGreen]),
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(Icons.add_a_photo_outlined, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 12),
            const Text(
              'Ketuk untuk menambah foto',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF3A3A3A)),
            ),
            const SizedBox(height: 4),
            const Text(
              'Kamera atau Galeri',
              style: TextStyle(fontSize: 11, color: Color(0xFFAAAAAA)),
            ),
          ],
        ),
      ),
    );
  }
}
