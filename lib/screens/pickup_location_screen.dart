import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/pickup_summary_sheet.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';
import 'pickup_address_map_screen.dart';

// Warna utama tema
const Color _kBlue  = Color(0xFF5DA1D2);

// Halaman penentuan lokasi dan waktu penjemputan
class PickupLocationScreen extends StatefulWidget {
  const PickupLocationScreen({
    super.key,
    required this.selectedWasteItems,
    required this.wastePhotoUrls,
    required this.priceTotal,
  });

  final int priceTotal;
  final Map<String, String> selectedWasteItems;
  final List<String> wastePhotoUrls;

  @override
  State<PickupLocationScreen> createState() => _PickupLocationScreenState();
}

class _PickupLocationScreenState extends State<PickupLocationScreen> {
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneController   = TextEditingController();
  final TextEditingController _dateController    = TextEditingController();
  final TextEditingController _timeController    = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  // Koordinat lokasi pilihan
  LatLng? _pickedLatLng;

  bool _isFetchingUser = true;
  bool _submitted = false;

  // Status kelengkapan formulir
  bool get _isContinueEnabled =>
      _addressController.text.trim().isNotEmpty &&
      _phoneController.text.trim().isNotEmpty &&
      _dateController.text.trim().isNotEmpty &&
      _timeController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _addressController.addListener(_onFormChanged);
    _phoneController.addListener(_onFormChanged);
    _dateController.addListener(_onFormChanged);
    _timeController.addListener(_onFormChanged);
    _fetchUserData();
  }

  @override
  void dispose() {
    _addressController
      ..removeListener(_onFormChanged)
      ..dispose();
    _phoneController
      ..removeListener(_onFormChanged)
      ..dispose();
    _dateController
      ..removeListener(_onFormChanged)
      ..dispose();
    _timeController
      ..removeListener(_onFormChanged)
      ..dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _onFormChanged() => setState(() {});

  // Ambil data alamat dan telepon dari profil pengguna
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
        final address = data['home_address'] as String? ?? '';
        final phone   = data['phone_number']  as String? ?? '';

        if (_addressController.text.isEmpty && address.isNotEmpty) {
          _addressController.text = address;
        }
        if (_phoneController.text.isEmpty && phone.isNotEmpty) {
          _phoneController.text = phone;
        }
      }
    } catch (e) {
      debugPrint('PickupLocationScreen: gagal fetch user data — $e');
    } finally {
      if (mounted) setState(() => _isFetchingUser = false);
    }
  }

  // Tampilkan pemilih tanggal
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 2),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _kBlue,
            onPrimary: Colors.white,
            surface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text =
            '${picked.day.toString().padLeft(2, '0')}/'
            '${picked.month.toString().padLeft(2, '0')}/'
            '${picked.year}';
      });
    }
  }

  // Tampilkan pemilih jam
  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _kBlue,
            onPrimary: Colors.white,
            surface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
        final hour   = picked.hourOfPeriod.toString().padLeft(2, '0');
        final minute = picked.minute.toString().padLeft(2, '0');
        final period = picked.period == DayPeriod.am ? 'AM' : 'PM';
        _timeController.text = '$hour:$minute $period';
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
        _pickedLatLng           = result['latLng']  as LatLng?;
      });
    }
  }

  // Tampilkan lembar ringkasan pesanan
  void _onContinue() {
    setState(() => _submitted = true);
    if (!_isContinueEnabled) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PickupSummarySheet(
        selectedWasteItems: widget.selectedWasteItems,
        wastePhotoUrls:     widget.wastePhotoUrls,
        priceTotal:         widget.priceTotal,
        address:            _addressController.text.trim(),
        phoneNumber:        _phoneController.text.trim(),
        selectedDate:       _selectedDate!,
        selectedTime:       _selectedTime!,
        message:            _messageController.text.trim(),
        pickedLatLng:       _pickedLatLng,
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
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Kartu ringkasan barang daur ulang
                    _buildWasteSummaryCard(),
                    const SizedBox(height: 24),

                    // Informasi lokasi dan kontak
                    _buildSectionHeading('Informasi Penjemputan'),
                    const SizedBox(height: 10),
                    _buildGroupContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _isFetchingUser
                              ? _buildSkeletonField(height: 80)
                              : GestureDetector(
                                  onTap: _openAddressMapPicker,
                                  child: AbsorbPointer(
                                    child: ResikaTextField(
                                      label: 'Alamat',
                                      hintText: 'Ketuk untuk memilih alamat di peta',
                                      controller: _addressController,
                                      maxLines: 3,
                                    ),
                                  ),
                                ),
                          if (_submitted && _addressController.text.trim().isEmpty) ...[
                            const SizedBox(height: 4),
                            const Text('Alamat wajib diisi.', style: TextStyle(fontSize: 12, color: Colors.red)),
                          ],
                          const SizedBox(height: 16),

                          _isFetchingUser
                              ? _buildSkeletonField(height: 52)
                              : ResikaTextField(
                                  label: 'Nomor Telepon',
                                  hintText: 'Nomor Telepon',
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                ),
                          if (_submitted && _phoneController.text.trim().isEmpty) ...[
                            const SizedBox(height: 4),
                            const Text('Nomor telepon wajib diisi.', style: TextStyle(fontSize: 12, color: Colors.red)),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Informasi tanggal dan waktu
                    _buildSectionHeading('Jadwal'),
                    const SizedBox(height: 10),
                    _buildGroupContainer(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildPickerField(
                                  label: 'Tanggal',
                                  hintText: 'Pilih Tanggal',
                                  controller: _dateController,
                                  icon: Icons.calendar_month_outlined,
                                  onTap: _pickDate,
                                ),
                                if (_submitted && _dateController.text.trim().isEmpty) ...[
                                  const SizedBox(height: 4),
                                  const Text('Wajib diisi.', style: TextStyle(fontSize: 12, color: Colors.red)),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildPickerField(
                                  label: 'Waktu',
                                  hintText: 'Pilih Waktu',
                                  controller: _timeController,
                                  icon: Icons.schedule_outlined,
                                  onTap: _pickTime,
                                ),
                                if (_submitted && _timeController.text.trim().isEmpty) ...[
                                  const SizedBox(height: 4),
                                  const Text('Wajib diisi.', style: TextStyle(fontSize: 12, color: Colors.red)),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Catatan tambahan
                    _buildSectionHeading('Informasi Tambahan'),
                    const SizedBox(height: 10),
                    _buildGroupContainer(
                      child: ResikaTextField(
                        label: 'Pesan',
                        hintText: 'Masukkan pesan Anda',
                        controller: _messageController,
                        maxLines: 4,
                      ),
                    ),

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

  // Kontainer pembungkus grup input
  Widget _buildGroupContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8E8E8), width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  // Kartu ringkasan barang daur ulang
  Widget _buildWasteSummaryCard() {
    final items      = widget.selectedWasteItems;
    final photoCount = widget.wastePhotoUrls.length;
    final firstPhotoUrl = widget.wastePhotoUrls.isNotEmpty
        ? widget.wastePhotoUrls.first
        : null;

    final entries = items.entries.toList();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8E8E8), width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          entries.isEmpty
              ? const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Text(
                    'Tidak ada sampah yang dipilih.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF888888)),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: List.generate(entries.length, (index) {
                    final entry = entries[index];
                    final isLast = index == entries.length - 1;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          child: Text(
                            '${entry.key} (${entry.value})',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                        ),
                        if (!isLast)
                          const Divider(
                            height: 1,
                            indent: 16,
                            endIndent: 16,
                            color: Color(0xFFEEEEEE),
                          ),
                      ],
                    );
                  }),
                ),

          if (entries.isNotEmpty)
            const Divider(
              height: 1,
              thickness: 1.5,
              indent: 16,
              endIndent: 16,
              color: Color(0xFFE8E8E8),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Row(
              children: [
                _buildThumbnail(firstPhotoUrl),
                const SizedBox(width: 12),
                Text(
                  photoCount == 0
                      ? 'Belum ada foto terlampir'
                      : '$photoCount foto terlampir',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF555555),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Miniatur foto sampah dari URL
  Widget _buildThumbnail(String? url) {
    if (url == null) return _buildThumbnailFallback();

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Image.network(
        url,
        width: 46,
        height: 46,
        fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F7FF),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(_kBlue),
                ),
              ),
            ),
          );
        },
        errorBuilder: (_, e2, err) => _buildThumbnailFallback(),
      ),
    );
  }

  // Tampilan cadangan jika foto tidak tersedia
  Widget _buildThumbnailFallback() {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4F8),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
      ),
      child: Icon(
        Icons.image_outlined,
        size: 20,
        color: Colors.grey.shade400,
      ),
    );
  }

  // Subjudul bagian
  Widget _buildSectionHeading(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Color(0xFF1A1A1A),
      ),
    );
  }

  // Input pilihan tanggal atau waktu
  Widget _buildPickerField({
    required String label,
    required String hintText,
    required TextEditingController controller,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final bool hasValue = controller.text.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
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

        GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 52,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasValue ? _kBlue : Colors.grey.shade300,
                width: hasValue ? 1.8 : 1.2,
              ),
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 14, right: 44),
                  child: Text(
                    hasValue ? controller.text : hintText,
                    style: TextStyle(
                      fontSize: 14,
                      color: hasValue
                          ? const Color(0xFF1A1A1A)
                          : const Color(0xFFAAAAAA),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Positioned(
                  right: 12,
                  child: Icon(
                    icon,
                    size: 20,
                    color: hasValue ? _kBlue : Colors.grey.shade400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Tampilan pemuatan saat mengambil data
  Widget _buildSkeletonField({required double height}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 80,
          height: 13,
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          height: height,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300, width: 1.2),
          ),
        ),
      ],
    );
  }
}
