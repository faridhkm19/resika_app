 import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../screens/login_screen.dart';
import '../screens/pickup_booking_success_screen.dart';
import 'gradient_continue_button.dart';

// Token warna konsisten dengan desain sistem
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Bottom sheet ringkasan rincian pesanan dan pemilihan metode pembayaran
class PickupSummarySheet extends StatefulWidget {
  const PickupSummarySheet({
    super.key,
    required this.selectedWasteItems,
    required this.wastePhotoUrls,
    required this.priceTotal,
    required this.address,
    required this.phoneNumber,
    required this.selectedDate,
    required this.selectedTime,
    this.message = '',
    this.pickedLatLng,
  });

  final Map<String, String> selectedWasteItems;
  final List<String>        wastePhotoUrls;
  final int                 priceTotal;
  final String              address;
  final String              phoneNumber;
  final DateTime            selectedDate;
  final TimeOfDay           selectedTime;
  final String              message;
  final LatLng?             pickedLatLng;

  @override
  State<PickupSummarySheet> createState() => _PickupSummarySheetState();
}

class _PickupSummarySheetState extends State<PickupSummarySheet> {
  String  selectedPaymentMethod = 'Cash';
  bool    _isLoading = false;

  bool get _isBookEnabled => !_isLoading;
  int  get _currentPrice  => widget.priceTotal;

  // Format harga ke format nominal Rupiah
  static String formatRupiah(int price) {
    final s      = price.toString();
    final buf    = StringBuffer('Rp');
    final offset = s.length % 3;
    for (int i = 0; i < s.length; i++) {
      if (i != 0 && (i - offset) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  // Menyimpan pesanan penjemputan baru ke koleksi Firestore
  Future<void> _onBook() async {
    if (!_isBookEnabled) return;

    // Guard: pastikan user sudah login sebelum melanjutkan booking
    final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      if (mounted) {
        showDialog<void>(
          context: context,
          builder: (dialogCtx) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text(
              'Login Diperlukan',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
            ),
            content: const Text(
              'Kamu perlu login terlebih dahulu untuk melakukan pemesanan pickup.',
              style: TextStyle(fontSize: 13, color: Color(0xFF3A3A3A)),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogCtx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
                child: const Text('Login', style: TextStyle(color: Color(0xFF5DA1D2), fontWeight: FontWeight.bold)),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: const Text('Batal', style: TextStyle(color: Color(0xFF888888))),
              ),
            ],
          ),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final uid = currentUser.uid;

      // Ambil nama lengkap pengguna dari Firestore
      String userName = '';
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .get();
        if (userDoc.exists) {
          userName = (userDoc.data()?['full_name'] as String?) ?? '';
        }
      } catch (e) {
        debugPrint('Error fetching user full_name from Firestore: $e');
      }

      // Simulasi status pembayaran berdasarkan metode yang dipilih
      String paymentStatus;
      bool   isPaymentSimulated;

      if (selectedPaymentMethod == 'QRIS') {
        if (mounted) {
          showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => const AlertDialog(
              backgroundColor: Colors.white,
              content: Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF5DA1D2)),
                  ),
                  SizedBox(width: 16),
                  Text('Memproses pembayaran...', style: TextStyle(fontSize: 14, color: Color(0xFF1A1A1A))),
                ],
              ),
            ),
          );
        }
        await Future.delayed(const Duration(milliseconds: 2500));
        if (mounted) Navigator.of(context, rootNavigator: true).pop();
        paymentStatus      = 'simulated_success';
        isPaymentSimulated = true;
      } else {
        paymentStatus      = 'pending';
        isPaymentSimulated = false;
      }

      // Format daftar jenis sampah
      final wasteItemsList = widget.selectedWasteItems.entries
          .map((e) => {'category': e.key, 'size': e.value})
          .toList();

      // Gabungkan tanggal dan jam penjemputan
      final scheduledDateTime = DateTime(
        widget.selectedDate.year,
        widget.selectedDate.month,
        widget.selectedDate.day,
        widget.selectedTime.hour,
        widget.selectedTime.minute,
      );

      // Konversi koordinat LatLng ke GeoPoint Firestore
      final GeoPoint? pickupGeoPoint = widget.pickedLatLng != null
          ? GeoPoint(widget.pickedLatLng!.latitude, widget.pickedLatLng!.longitude)
          : null;

      final requestData = {
        'user_id':                   uid,
        'user_name':                 userName,
        'user_phone':                widget.phoneNumber,
        'waste_items':               wasteItemsList,
        'waste_photo_urls':          widget.wastePhotoUrls,
        'pickup_address':            widget.address,
        'pickup_location_geopoint':  pickupGeoPoint,
        'scheduled_date':            Timestamp.fromDate(scheduledDateTime),
        'additional_notes':          widget.message,
        'vehicle_type':              '',
        'price_estimate':            widget.priceTotal,
        'payment_method':            selectedPaymentMethod,
        'payment_status':            paymentStatus,
        'is_payment_simulated':      isPaymentSimulated,
        'status':                    'pending_acceptance',
        'assigned_operator_id':      null,
        'created_at':                FieldValue.serverTimestamp(),
        'updated_at':                FieldValue.serverTimestamp(),
      };

      // Simpan dokumen pesanan baru ke Firestore
      final docRef = await FirebaseFirestore.instance
          .collection('pickup_requests')
          .add(requestData);

      if (mounted) {
        Navigator.of(context).pop();
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PickupBookingSuccessScreen(bookingId: docRef.id),
          ),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('Error in _onBook saving to Firestore: $e\n$stackTrace');
      if (mounted) {
        showDialog<void>(
          context: context,
          builder: (dialogCtx) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text(
              'Booking Gagal',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
            ),
            content: Text(
              'Terjadi kesalahan saat menyimpan ke Firestore:\n\n$e',
              style: const TextStyle(fontSize: 13, color: Color(0xFF3A3A3A)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: const Text('OK', style: TextStyle(color: Color(0xFF5DA1D2), fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Membuka modal pemilihan metode pembayaran
  void _showPaymentSelector() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _PaymentSelectorSheet(
        currentMethod: selectedPaymentMethod,
        onSelect:      (m) => setState(() => selectedPaymentMethod = m),
      ),
    );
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
          const SizedBox(height: 8),
          _buildPriceSummaryRow(),
          const Divider(height: 1, thickness: 1, color: Color(0xFFE8E8E8)),
          _buildPaymentRow(),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: _buildBookButton(),
          ),
        ],
      ),
    );
  }

  // Row statis ringkasan harga
  Widget _buildPriceSummaryRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F7FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.receipt_long, size: 24, color: _kBlue),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Biaya Penjemputan",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "Dihitung berdasarkan ukuran sampah",
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: Color(0xFF888888)),
                ),
              ],
            ),
          ),
          Text(
            formatRupiah(widget.priceTotal),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }

  // Row pembayaran
  Widget _buildPaymentRow() {
    return InkWell(
      onTap: _showPaymentSelector,
      splashColor: const Color(0x0A5DA1D2),
      highlightColor: const Color(0x055DA1D2),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F7FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.payment_outlined, size: 24, color: _kBlue),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Metode Pembayaran",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    selectedPaymentMethod,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: Color(0xFF888888)),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 20, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  // Tombol aksi pemesanan dengan indikator loading
  Widget _buildBookButton() {
    final bool enabled = _isBookEnabled;
    return GestureDetector(
      onTap: enabled ? _onBook : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: (enabled || _isLoading)
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_kBlue, _kGreen],
                )
              : null,
          color: (enabled || _isLoading) ? null : Colors.grey.shade300,
          boxShadow: (enabled || _isLoading)
              ? const [BoxShadow(color: Color(0x335DA1D2), blurRadius: 8, offset: Offset(0, 3))]
              : null,
        ),
        child: _isLoading
            ? const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Text(
                      'Pesan',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: enabled ? Colors.white : Colors.grey.shade600),
                    ),
                    const Spacer(),
                    if (enabled) ...[
                      Text(
                        formatRupiah(_currentPrice),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.25), shape: BoxShape.circle),
                        child: const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Colors.white),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

// Bottom sheet untuk memilih metode pembayaran
class _PaymentSelectorSheet extends StatefulWidget {
  const _PaymentSelectorSheet({
    required this.currentMethod,
    required this.onSelect,
  });

  final String                currentMethod;
  final void Function(String) onSelect;

  @override
  State<_PaymentSelectorSheet> createState() => _PaymentSelectorSheetState();
}

class _PaymentSelectorSheetState extends State<_PaymentSelectorSheet> {
  late String _selected;

  static const List<_PaymentOption> _activeMethods = [
    _PaymentOption(label: 'Cash', subLabel: '', icon: Icons.payments_outlined),
    _PaymentOption(label: 'QRIS', subLabel: "Pindai kode QR pengemudi untuk membayar", icon: Icons.qr_code_2_outlined),
  ];

  static const List<_PaymentOption> _additionalMethods = [
    _PaymentOption(label: 'Resika Tabungan by Bang', subLabel: 'Aktifkan & dapatkan bunga 2,5% saat mem..', icon: Icons.savings_outlined),
    _PaymentOption(label: 'Kartu kredit atau debit', subLabel: 'Visa, Mastercard, AMEX, dan JCB', icon: Icons.credit_card_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _selected = widget.currentMethod;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pilih Metode Pembayaran', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A))),
                        SizedBox(height: 4),
                        Text('Pilih bagaimana Anda ingin membayar penjemputan ini.', style: TextStyle(fontSize: 13, color: Color(0xFF888888), height: 1.45)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(color: Colors.grey.shade100, shape: BoxShape.circle),
                      child: Icon(Icons.close, size: 18, color: Colors.grey.shade600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _buildResiCoinsSection(),
            const SizedBox(height: 20),
            _buildSectionLabel(title: 'Metode Pembayaran', subtitle: 'Pilih metode pembayaran utama Anda.'),
            const SizedBox(height: 8),
            const Divider(height: 1, thickness: 1, color: Color(0xFFE8E8E8)),
            ..._activeMethods.map((option) {
              final bool isActive = _selected == option.label;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildActiveRow(option: option, isActive: isActive),
                  if (option != _activeMethods.last)
                    const Divider(height: 1, thickness: 1, color: Color(0xFFE8E8E8)),
                ],
              );
            }),
            const Divider(height: 1, thickness: 1, color: Color(0xFFE8E8E8)),
            const SizedBox(height: 20),
            _buildSectionLabel(title: 'Metode Tambahan', subtitle: null),
            const SizedBox(height: 8),
            const Divider(height: 1, thickness: 1, color: Color(0xFFE8E8E8)),
            ..._additionalMethods.map((option) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDisabledRow(option: option),
                if (option != _additionalMethods.last)
                  const Divider(height: 1, thickness: 1, color: Color(0xFFE8E8E8)),
              ],
            )),
            const Divider(height: 1, thickness: 1, color: Color(0xFFE8E8E8)),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: GradientContinueButton(
                label: 'Lanjutkan',
                isEnabled: true,
                onPressed: () { widget.onSelect(_selected); Navigator.of(context).pop(); },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResiCoinsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF8F8F8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8E8E8), width: 1.2),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(color: const Color(0xFFFFF8E7), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.monetization_on_outlined, size: 22, color: Color(0xFFE8A020)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('ResiCoins', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
                      const SizedBox(height: 2),
                      Text('Saldo: 0', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey.shade600)),
                      const SizedBox(height: 2),
                      Text('Otomatis diterapkan. Matikan di pengaturan', style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey.shade500, height: 1.3)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {},
                  child: Icon(Icons.info_outline_rounded, size: 20, color: Colors.grey.shade400),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              '1 Resika Coin sama dengan Rp1. Anda dapat menggabungkan Resika Coins dengan metode pembayaran lain untuk transaksi Anda.',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel({required String title, String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
          ],
        ],
      ),
    );
  }

  Widget _buildActiveRow({required _PaymentOption option, required bool isActive}) {
    return InkWell(
      onTap: () => setState(() => _selected = option.label),
      splashColor: const Color(0x0A5DA1D2),
      highlightColor: const Color(0x055DA1D2),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFF0F7FF) : Colors.transparent,
          border: Border(left: BorderSide(color: isActive ? _kBlue : Colors.transparent, width: 3)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(21, 16, 24, 16),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: isActive ? const Color(0xFFDDEEF9) : const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(option.icon, size: 24, color: isActive ? _kBlue : Colors.grey.shade500),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                        color: isActive ? const Color(0xFF1A1A1A) : const Color(0xFF3A3A3A),
                      ),
                    ),
                    if (option.subLabel.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        option.subLabel,
                        style: TextStyle(fontSize: 12, color: isActive ? _kBlue : const Color(0xFF888888)),
                      ),
                    ],
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 20, height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: isActive ? _kBlue : Colors.grey.shade400, width: isActive ? 5.5 : 1.5),
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDisabledRow({required _PaymentOption option}) {
    return Opacity(
      opacity: 0.40,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(10)),
              child: Icon(option.icon, size: 24, color: Colors.grey.shade500),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(option.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF3A3A3A))),
                  if (option.subLabel.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(option.subLabel, style: const TextStyle(fontSize: 12, color: Color(0xFF888888)), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ],
              ),
            ),
            Container(
              width: 20, height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade400, width: 1.5),
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Model data opsi metode pembayaran
class _PaymentOption {
  const _PaymentOption({required this.label, required this.icon, this.subLabel = ''});
  final String   label;
  final IconData icon;
  final String   subLabel;
}
