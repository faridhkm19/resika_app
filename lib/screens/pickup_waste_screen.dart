import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_page_header.dart';
import 'pickup_location_screen.dart';

// Warna dasar antarmuka
const Color _kBlue  = Color(0xFF5DA1D2);

// Model kategori sampah
class _WasteType {
  const _WasteType({required this.name, required this.icon});
  final String name;
  final IconData icon;
}

// Model opsi ukuran dan tarif
class _SizeOption {
  const _SizeOption({required this.label, required this.maxWeight, required this.price});
  final String label;
  final String maxWeight;
  final int    price;
}

// Halaman pemilihan jenis sampah dan unggah foto
class PickupWasteScreen extends StatefulWidget {
  const PickupWasteScreen({super.key});

  @override
  State<PickupWasteScreen> createState() => _PickupWasteScreenState();
}

class _PickupWasteScreenState extends State<PickupWasteScreen> {
  final Map<String, String> selectedWasteItems = {};
  final List<String> wastePhotoUrls = [];
  bool isUploadingPhoto = false;
  bool _submitted = false;

  // Daftar kategori sampah
  static const List<_WasteType> _wasteTypes = [
    _WasteType(name: 'Kertas',          icon: Icons.description),
    _WasteType(name: 'Plastik',         icon: Icons.local_drink),
    _WasteType(name: 'Elektronik',      icon: Icons.electrical_services),
    _WasteType(name: 'Logam',           icon: Icons.hardware),
    _WasteType(name: 'Kaca',            icon: Icons.wine_bar),
    _WasteType(name: 'Kardus',          icon: Icons.inventory_2),
    _WasteType(name: 'Gabus / Busa',    icon: Icons.inventory),
  ];

  // Kelayakan kelanjutan formulir
  bool get _isContinueEnabled =>
      selectedWasteItems.isNotEmpty && wastePhotoUrls.isNotEmpty;

  // Tampilkan opsi ukuran sampah
  void _showWasteSizeSheet(String wasteName) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _WasteSizeSheet(
        wasteName: wasteName,
        initialSize: selectedWasteItems[wasteName],
        onSave: (String chosenSize) {
          setState(() => selectedWasteItems[wasteName] = chosenSize);
        },
      ),
    );
  }

  // Ambil dan unggah foto dokumentasi
  Future<void> _pickAndUploadPhoto() async {
    final XFile? file = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (file == null) return;

    setState(() => isUploadingPhoto = true);

    try {
      final bytes = await file.readAsBytes();
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anonymous';
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'pickup_${uid}_$timestamp.jpg';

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

      setState(() => wastePhotoUrls.add(publicUrl));
    } catch (e) {
      debugPrint('PickupWasteScreen: upload foto gagal — $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Gagal mengupload foto. Periksa koneksi internet Anda.',
            ),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isUploadingPhoto = false);
    }
  }

  // Hitung total estimasi biaya
  int get _priceTotal {
    int total = 0;
    for (final sizeLabel in selectedWasteItems.values) {
      if (sizeLabel == 'Kecil')         { total += 5000; }
      else if (sizeLabel == 'Sedang')    { total += 10000; }
      else if (sizeLabel == 'Besar')     { total += 15000; }
    }
    return total;
  }

  // Navigasi ke lokasi penjemputan
  void _onContinue() {
    setState(() => _submitted = true);
    if (!_isContinueEnabled) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PickupLocationScreen(
          selectedWasteItems: Map.from(selectedWasteItems),
          wastePhotoUrls: List.from(wastePhotoUrls),
          priceTotal: _priceTotal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header halaman
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: ResikaPageHeader(
                title: 'Penjemputan',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Detail Sampah',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 8),

                    const Text(
                      'Pilih jenis sampah dan estimasi beratnya. '
                      'Tidak ada batas minimum.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF888888),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Daftar jenis sampah
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _wasteTypes.length,
                      separatorBuilder: (_, idx) => const Divider(
                        height: 1,
                        color: Color(0xFFE8E8E8),
                      ),
                      itemBuilder: (context, index) {
                        final waste = _wasteTypes[index];
                        return _buildWasteRow(waste);
                      },
                    ),

                    if (_submitted && selectedWasteItems.isEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Pilih minimal satu jenis sampah.',
                        style: TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ],

                    const SizedBox(height: 28),

                    // Unggah foto dokumentasi
                    _buildPhotoSection(),

                    if (_submitted && wastePhotoUrls.isEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Unggah minimal satu foto sampah.',
                        style: TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ],

                    const SizedBox(height: 32),

                    // Tombol konfirmasi
                    GradientContinueButton(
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

  // Baris kategori sampah
  Widget _buildWasteRow(_WasteType waste) {
    final bool isSelected = selectedWasteItems.containsKey(waste.name);
    final String selectedSize = selectedWasteItems[waste.name] ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F7FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              waste.icon,
              size: 22,
              color: _kBlue,
            ),
          ),
          const SizedBox(width: 14),

          Expanded(
            child: Text(
              waste.name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ),
          const SizedBox(width: 12),

          _buildSelectButton(waste.name, isSelected, selectedSize),
        ],
      ),
    );
  }

  // Tombol opsi ukuran
  Widget _buildSelectButton(
    String wasteName,
    bool isSelected,
    String selectedSize,
  ) {
    if (isSelected) {
      return GestureDetector(
        onTap: () => _showWasteSizeSheet(wasteName),
        child: Container(
          width: 80,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: Border.all(color: _kBlue, width: 1.5),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            selectedSize,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () => _showWasteSizeSheet(wasteName),
      child: Container(
        width: 80,
        height: 36,
        decoration: BoxDecoration(
          color: _kBlue,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: const Text(
          'Pilih',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  // Tampilan daftar foto
  Widget _buildPhotoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Foto Sampah',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Tambahkan foto untuk membantu pengemudi mengenali sampah Anda.',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: Color(0xFF888888),
          ),
        ),
        const SizedBox(height: 12),

        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ...wastePhotoUrls.map((url) => _buildThumbnail(url)),
            _buildCameraButton(),
          ],
        ),
      ],
    );
  }

  // Tampilan foto sampah
  Widget _buildThumbnail(String url) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        width: 100,
        height: 100,
        fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return Container(
            width: 100,
            height: 100,
            color: const Color(0xFFF0F7FF),
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(_kBlue),
                ),
              ),
            ),
          );
        },
        errorBuilder: (_, e2, err) => Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: const Color(0xFFF0F7FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.broken_image_outlined,
              color: Color(0xFF888888), size: 28),
        ),
      ),
    );
  }

  // Tombol tambah foto
  Widget _buildCameraButton() {
    return GestureDetector(
      onTap: isUploadingPhoto ? null : _pickAndUploadPhoto,
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: const Color(0xFFF7F9FC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFCCCCCC),
            width: 1.5,
          ),
        ),
        child: isUploadingPhoto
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
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo_outlined,
                    size: 28,
                    color: Colors.grey.shade500,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tambah Foto',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// Lembar pilihan ukuran sampah
class _WasteSizeSheet extends StatefulWidget {
  const _WasteSizeSheet({
    required this.wasteName,
    required this.onSave,
    this.initialSize,
  });

  final String wasteName;
  final String? initialSize;
  final void Function(String chosenSize) onSave;

  @override
  State<_WasteSizeSheet> createState() => _WasteSizeSheetState();
}

class _WasteSizeSheetState extends State<_WasteSizeSheet> {
  // Opsi ukuran dan tarif
  static const List<_SizeOption> _sizes = [
    _SizeOption(label: 'Kecil',  maxWeight: 'Maks. 5kg',  price: 5000),
    _SizeOption(label: 'Sedang', maxWeight: 'Maks. 15kg', price: 10000),
    _SizeOption(label: 'Besar',  maxWeight: 'Maks. 30kg', price: 15000),
  ];

  String? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialSize;
  }

  void _toggle(String label) {
    setState(() => _selected = (_selected == label) ? null : label);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header lembar pilihan
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pilih Ukuran Sampah',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Ini membantu pengemudi menangani penjemputan dengan lebih efisien.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF888888),
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close,
                      size: 18,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Daftar opsi ukuran
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: _sizes.map((option) {
                final bool isActive = _selected == option.label;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GestureDetector(
                    onTap: () => _toggle(option.label),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isActive
                              ? _kBlue
                              : const Color(0xFFE0E0E0),
                          width: isActive ? 1.8 : 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  option.label,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: isActive
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: const Color(0xFF1A1A1A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  option.maxWeight,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                    color: Color(0xFF888888),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          Text(
                            'Rp${_formatPrice(option.price)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                          const SizedBox(width: 12),

                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isActive
                                    ? _kBlue
                                    : Colors.grey.shade400,
                                width: isActive ? 6.0 : 1.5,
                              ),
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),

          // Tombol simpan pilihan
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: GradientContinueButton(
              label: 'Simpan',
              isEnabled: _selected != null,
              onPressed: () {
                if (_selected != null) {
                  widget.onSave(_selected!);
                  Navigator.of(context).pop();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  // Format nominal rupiah
  String _formatPrice(int price) {
    final s = price.toString();
    final buf = StringBuffer();
    final offset = s.length % 3;
    for (int i = 0; i < s.length; i++) {
      if (i != 0 && (i - offset) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}
