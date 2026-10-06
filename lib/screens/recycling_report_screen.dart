import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/app_enums.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/recycling/domain/recycling_report_model.dart';
import '../features/recycling/providers/recycling_notifiers.dart';
import 'recycling_pending_screen.dart';

const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

class _KategoriDaurUlang {
  const _KategoriDaurUlang({
    required this.id,
    required this.label,
    required this.icon,
    required this.keterangan,
  });
  final String   id;
  final String   label;
  final IconData icon;
  final String   keterangan;
}

class RecyclingReportScreen extends ConsumerStatefulWidget {
  const RecyclingReportScreen({super.key, required this.initialPhoto});
  final XFile initialPhoto;

  @override
  ConsumerState<RecyclingReportScreen> createState() => _RecyclingReportScreenState();
}

class _RecyclingReportScreenState extends ConsumerState<RecyclingReportScreen> {
  String?             _photoUrl;
  _KategoriDaurUlang? _selectedKategori;
  final TextEditingController _descController = TextEditingController();
  bool _isUploading  = true;
  bool _isSubmitting = false;

  static const List<_KategoriDaurUlang> _daftarKategori = [
    _KategoriDaurUlang(id: 'Plastic',    label: 'Plastik',    icon: Icons.local_drink,        keterangan: 'Botol, kantong, wadah plastik'),
    _KategoriDaurUlang(id: 'Paper',      label: 'Kertas',     icon: Icons.description,         keterangan: 'Koran, majalah, kertas HVS'),
    _KategoriDaurUlang(id: 'Cardboard',  label: 'Kardus',     icon: Icons.inventory_2,         keterangan: 'Kotak kardus, karton tebal'),
    _KategoriDaurUlang(id: 'Glass',      label: 'Kaca',       icon: Icons.wine_bar,            keterangan: 'Botol kaca, toples, cermin'),
    _KategoriDaurUlang(id: 'Metal',      label: 'Logam',      icon: Icons.hardware,            keterangan: 'Kaleng aluminium, besi, tembaga'),
    _KategoriDaurUlang(id: 'Electronic', label: 'Elektronik', icon: Icons.electrical_services, keterangan: 'HP, baterai, kabel, perangkat elektronik'),
    _KategoriDaurUlang(id: 'Textile',    label: 'Tekstil',    icon: Icons.checkroom,           keterangan: 'Pakaian bekas, kain, sepatu'),
  ];

  bool get _bisaSubmit =>
      _selectedKategori != null && _photoUrl != null && !_isSubmitting;

  @override
  void initState() {
    super.initState();
    _uploadFoto();
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  Future<void> _uploadFoto() async {
    try {
      final user = ref.read(currentUserProvider).valueOrNull;
      final uid = user?.id ?? 'anonymous';
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName  = 'recycling_${uid}_$timestamp.jpg';
      final bytes     = await widget.initialPhoto.readAsBytes();

      await Supabase.instance.client.storage
          .from('resika-photo')
          .uploadBinary(fileName, bytes,
              fileOptions: const FileOptions(contentType: 'image/jpeg'));

      final publicUrl = Supabase.instance.client.storage
          .from('resika-photo')
          .getPublicUrl(fileName);

      if (mounted) setState(() => _photoUrl = publicUrl);
    } catch (e) {
      debugPrint('RecyclingReportScreen: upload foto gagal -- $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content        : const Text('Gagal mengupload foto. Periksa koneksi internet.'),
          backgroundColor: Colors.red.shade600,
          behavior       : SnackBarBehavior.floating,
          shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _tampilkanPilihKategori() {
    showModalBottomSheet<void>(
      context        : context,
      backgroundColor: Colors.white,
      shape          : const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36, height: 4,
                margin    : const EdgeInsets.only(top: 12, bottom: 16),
                decoration: BoxDecoration(
                  color       : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                child  : Align(
                  alignment: Alignment.centerLeft,
                  child    : Text('Pilih Bahan Dasar',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A))),
                ),
              ),
              ..._daftarKategori.map((kat) => ListTile(
                leading: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    gradient    : const LinearGradient(colors: [_kBlue, _kGreen]),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(kat.icon, color: Colors.white, size: 18),
                ),
                title   : Text(kat.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: Text(kat.keterangan, style: const TextStyle(fontSize: 12, color: Color(0xFF888888))),
                trailing: _selectedKategori?.id == kat.id
                    ? const Icon(Icons.check_circle_rounded, color: _kGreen) : null,
                onTap: () {
                  setState(() => _selectedKategori = kat);
                  Navigator.of(context).pop();
                },
              )),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _kirimLaporan() async {
    if (!_bisaSubmit) return;
    setState(() => _isSubmitting = true);

    try {
      final user = ref.read(currentUserProvider).valueOrNull;
      if (user == null) throw Exception('Sesi pengguna tidak ditemukan.');

      final userName = user.fullName;

      final report = RecyclingReportModel(
        id: '',
        userId: user.id,
        userName: userName,
        itemCategory: WasteCategory.fromString(_selectedKategori!.id),
        photoUrl: _photoUrl!,
        description: _descController.text.trim(),
        verificationStatus: RecyclingVerificationStatus.pending,
        verifiedBy: null,
        coinAwarded: 0,
        submittedAt: DateTime.now(),
        verifiedAt: null,
      );

      final docId = await ref
          .read(recyclingActionsProvider.notifier)
          .submitReport(report);

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => RecyclingPendingScreen(reportId: docId)),
      );
    } catch (e) {
      debugPrint('RecyclingReportScreen: gagal kirim laporan -- $e');
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content        : const Text('Gagal mengirim laporan. Silakan coba lagi.'),
          backgroundColor: Colors.red.shade600,
          behavior       : SnackBarBehavior.floating,
          shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final imageFile  = File(widget.initialPhoto.path);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit     : StackFit.expand,
        children: [

          Image.file(
            imageFile,
            fit         : BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              color: Colors.grey.shade900,
              child: const Center(
                child: Icon(Icons.broken_image_outlined, color: Colors.white38, size: 64),
              ),
            ),
          ),

          Positioned(
            bottom: 0, left: 0, right: 0,
            child : SafeArea(
              top   : false,
              child : Container(
                decoration: const BoxDecoration(
                  color       : Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  boxShadow   : [
                    BoxShadow(color: Colors.black26, blurRadius: 20, offset: Offset(0, -4)),
                  ],
                ),
                padding: EdgeInsets.fromLTRB(20, 8, 20, safeBottom + 16),
                child  : Column(
                  mainAxisSize      : MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Center(
                      child: Container(
                        width: 36, height: 4,
                        margin    : const EdgeInsets.only(top: 10, bottom: 16),
                        decoration: BoxDecoration(
                          color       : const Color(0xFFE0E0E0),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size : 18,
                            color: Color(0xFF444444),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Laporkan Daur Ulang',
                          style: TextStyle(
                            fontSize  : 18,
                            fontWeight: FontWeight.w700,
                            color     : Color(0xFF1A1A1A),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [

                        Expanded(
                          child: GestureDetector(
                            onTap: _tampilkanPilihKategori,
                            child: Container(
                              padding   : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color       : _selectedKategori != null
                                    ? _kBlue.withValues(alpha: 0.06)
                                    : const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(14),
                                border      : Border.all(
                                  color: _selectedKategori != null
                                      ? _kBlue.withValues(alpha: 0.35)
                                      : const Color(0xFFE8E8E8),
                                ),
                              ),
                              child: Row(
                                children: [
                                  if (_selectedKategori != null) ...[
                                    Container(
                                      width: 26, height: 26,
                                      decoration: BoxDecoration(
                                        gradient    : const LinearGradient(colors: [_kBlue, _kGreen]),
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                      child: Icon(_selectedKategori!.icon, color: Colors.white, size: 14),
                                    ),
                                    const SizedBox(width: 10),
                                  ],
                                  Expanded(
                                    child: Text(
                                      _selectedKategori?.label ?? 'Pilih Bahan Dasar',
                                      style: TextStyle(
                                        fontSize  : 14,
                                        fontWeight: _selectedKategori != null ? FontWeight.w700 : FontWeight.w400,
                                        color     : _selectedKategori != null
                                            ? const Color(0xFF1A1A1A)
                                            : const Color(0xFF999999),
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: _selectedKategori != null ? _kBlue : const Color(0xFFCCCCCC),
                                    size : 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        GestureDetector(
                          onTap: _bisaSubmit ? _kirimLaporan : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width : 50, height: 50,
                            decoration: BoxDecoration(
                              gradient: _bisaSubmit
                                  ? const LinearGradient(
                                      colors: [_kGreen, _kBlue],
                                      begin : Alignment.topLeft,
                                      end   : Alignment.bottomRight,
                                    )
                                  : null,
                              color: _bisaSubmit ? null : const Color(0xFFEEEEEE),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: (_isSubmitting || _isUploading)
                                  ? SizedBox(
                                      width: 22, height: 22,
                                      child: CircularProgressIndicator(
                                        color      : _isUploading ? _kBlue : Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Icon(
                                      Icons.send_rounded,
                                      color: _bisaSubmit ? Colors.white : const Color(0xFFCCCCCC),
                                      size : 22,
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    const Text(
                      'Deskripsi Barang (Opsional)',
                      style: TextStyle(
                        fontSize  : 13,
                        fontWeight: FontWeight.w600,
                        color     : Color(0xFF555555),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const SizedBox(height: 10),

                    TextField(
                      controller: _descController,
                      maxLines  : 3,
                      style     : const TextStyle(fontSize: 14, color: Color(0xFF1A1A1A)),
                      decoration: InputDecoration(
                        hintText      : 'Contoh: gelas ini didaur ulang dari kaca bekas...',
                        hintStyle     : const TextStyle(color: Color(0xFFBBBBBB), fontSize: 13),
                        contentPadding: const EdgeInsets.all(14),
                        filled        : true,
                        fillColor     : const Color(0xFFFAFAFA),
                        enabledBorder : OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide  : const BorderSide(color: Color(0xFFEAEAEA)),
                        ),
                        focusedBorder : OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide  : const BorderSide(color: _kBlue, width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
