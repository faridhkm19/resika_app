 import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/utils/app_enums.dart';
import '../../auth/providers/auth_providers.dart';
import '../domain/pickup_request_model.dart';
import '../domain/waste_item_model.dart';
import '../providers/pickup_notifiers.dart';
import '../../resicoin/domain/resicoin_transaction_model.dart';
import '../../../screens/login_screen.dart';
import '../../../screens/pickup_booking_success_screen.dart';
import '../../../widgets/gradient_continue_button.dart';

const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

class PickupSummarySheet extends ConsumerStatefulWidget {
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
  ConsumerState<PickupSummarySheet> createState() => _PickupSummarySheetState();
}

class _PickupSummarySheetState extends ConsumerState<PickupSummarySheet> {
  String  selectedPaymentMethod = 'Cash';
  int     _resicoinsUsed = 0;
  bool    _isLoading = false;

  bool get _isBookEnabled => !_isLoading;
  int  get _currentPrice  => widget.priceTotal;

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

  Future<void> _onBook() async {
    if (!_isBookEnabled) return;

    final currentUser = ref.read(currentUserProvider).valueOrNull;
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

      // Konversi Map<String,String> ke List<WasteItemModel>
      // Key = WasteCategory.value (English e.g. 'Plastic'), Value = WasteSize.label (Indonesia e.g. 'Kecil')
      final wasteItemsList = widget.selectedWasteItems.entries.map((e) {
        return WasteItemModel(
          category: WasteCategory.fromString(e.key),   // Key sudah English — konversi tepat
          size    : WasteSize.fromString(e.value),     // Value bisa 'Kecil' atau 'Small' — keduanya didukung
        );
      }).toList();

      final scheduledDateTime = DateTime(
        widget.selectedDate.year,
        widget.selectedDate.month,
        widget.selectedDate.day,
        widget.selectedTime.hour,
        widget.selectedTime.minute,
      );

      final GeoPoint? pickupGeoPoint = widget.pickedLatLng != null
          ? GeoPoint(widget.pickedLatLng!.latitude, widget.pickedLatLng!.longitude)
          : null;

      final request = PickupRequestModel(
        id: '',
        userId: currentUser.id,
        userName: currentUser.fullName.isNotEmpty ? currentUser.fullName : 'Pengguna',
        userPhone: widget.phoneNumber,
        wasteItems: wasteItemsList,
        vehicleType: '',
        pickupAddress: widget.address,
        pickupLocationGeopoint: pickupGeoPoint,
        scheduledDate: scheduledDateTime,
        additionalNotes: widget.message,
        wastePhotoUrls: widget.wastePhotoUrls,
        priceEstimate: widget.priceTotal,
        paymentMethod: PaymentMethod.fromString(selectedPaymentMethod),
        paymentStatus: PaymentStatus.fromString(paymentStatus),
        isPaymentSimulated: isPaymentSimulated,
        status: PickupStatus.pendingAcceptance,
        resicoinUsed: _resicoinsUsed,
        rewardsCredited: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final docId = await ref
          .read(pickupActionsProvider.notifier)
          .submitPickup(request);

      // Potong saldo ResiCoin jika digunakan
      if (_resicoinsUsed > 0) {
        try {
          await ref.read(resiCoinRepositoryProvider).createTransaction(
            ResicoinTransactionModel(
              id: '',
              userId: currentUser.id,
              type: TransactionType.spendPickup,
              amount: _resicoinsUsed,
              status: TransactionStatus.completed,
              relatedReportId: docId,
              createdAt: DateTime.now(),
            ),
          );
        } catch (e) {
          debugPrint('Error memotong saldo ResiCoins: $e');
        }
      }

      if (mounted) {
        Navigator.of(context).pop();
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PickupBookingSuccessScreen(bookingId: docId),
          ),
        );
      }
    } on AppException catch (e) {
      if (mounted) {
        showDialog<void>(
          context: context,
          builder: (dialogCtx) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Booking Gagal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A))),
            content: Text(e.message, style: const TextStyle(fontSize: 13, color: Color(0xFF3A3A3A))),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: const Text('OK', style: TextStyle(color: Color(0xFF5DA1D2), fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('Error in _onBook: $e\n$stackTrace');
      if (mounted) {
        showDialog<void>(
          context: context,
          builder: (dialogCtx) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Booking Gagal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A))),
            content: Text('Terjadi kesalahan: $e', style: const TextStyle(fontSize: 13, color: Color(0xFF3A3A3A))),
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

  void _showPaymentSelector() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _PaymentSelectorSheet(
        currentMethod:        selectedPaymentMethod,
        currentResicoinsUsed: _resicoinsUsed,
        priceTotal:           widget.priceTotal,
        onSelect: (method, coinsUsed) => setState(() {
          selectedPaymentMethod = method;
          _resicoinsUsed        = coinsUsed;
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom +
                MediaQuery.of(context).padding.bottom,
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

  Widget _buildPaymentRow() {
    final bool usesCoins  = _resicoinsUsed > 0;
    
    final IconData paymentIcon = Icons.payment_outlined;

    String displayMethod;
    if (usesCoins) {
      if (selectedPaymentMethod == 'ResiCoins') {
        displayMethod = 'ResiCoins $_resicoinsUsed';
      } else if (selectedPaymentMethod.startsWith('ResiCoins+')) {
        final primary = selectedPaymentMethod.substring('ResiCoins+'.length);
        final remaining = widget.priceTotal - _resicoinsUsed;
        displayMethod = 'ResiCoins $_resicoinsUsed + $primary ${formatRupiah(remaining)}';
      } else {
        displayMethod = selectedPaymentMethod;
      }
    } else {
      displayMethod = selectedPaymentMethod;
    }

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
              child: Icon(paymentIcon, size: 24, color: _kBlue),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Metode Pembayaran',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    displayMethod,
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

class _PaymentSelectorSheet extends ConsumerStatefulWidget {
  const _PaymentSelectorSheet({
    required this.currentMethod,
    required this.currentResicoinsUsed,
    required this.priceTotal,
    required this.onSelect,
  });

  final String                     currentMethod;
  final int                        currentResicoinsUsed;
  final int                        priceTotal;
  final void Function(String, int) onSelect;

  @override
  ConsumerState<_PaymentSelectorSheet> createState() => _PaymentSelectorSheetState();
}

class _PaymentSelectorSheetState extends ConsumerState<_PaymentSelectorSheet> {
  bool    _useResicoins = false;
  String? _primaryMethod;
  int     _resicoinsBalance = 0;
  bool    _isLoadingBalance = true;

  static const List<_PaymentOption> _primaryMethods = [
    _PaymentOption(label: 'Cash', subLabel: '', icon: Icons.payments_outlined),
    _PaymentOption(label: 'QRIS', subLabel: 'Pindai kode QR pengemudi untuk membayar', icon: Icons.qr_code_2_outlined),
  ];

  static const List<_PaymentOption> _additionalMethods = [
    _PaymentOption(label: 'Resika Tabungan by Bang', subLabel: 'Aktifkan & dapatkan bunga 2,5% saat mem..', icon: Icons.savings_outlined),
    _PaymentOption(label: 'Kartu kredit atau debit', subLabel: 'Visa, Mastercard, AMEX, dan JCB', icon: Icons.credit_card_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _useResicoins = widget.currentResicoinsUsed > 0;
    if (widget.currentMethod == 'ResiCoins') {
      _primaryMethod = null;
    } else if (widget.currentMethod.startsWith('ResiCoins+')) {
      _primaryMethod = widget.currentMethod.substring('ResiCoins+'.length);
    } else if (widget.currentMethod.isNotEmpty) {
      _primaryMethod = widget.currentMethod;
    } else {
      _primaryMethod = 'Cash';
    }
    _fetchBalance();
  }

  Future<void> _fetchBalance() async {
    final balance = ref.read(currentUserProvider).valueOrNull?.resicoinBalance ?? 0;
    if (mounted) setState(() { _resicoinsBalance = balance; _isLoadingBalance = false; });
  }

  int get _remainingAfterCoins =>
      _useResicoins ? (widget.priceTotal - _resicoinsBalance).clamp(0, widget.priceTotal) : widget.priceTotal;

  int get _coinsToUse =>
      _useResicoins ? _resicoinsBalance.clamp(0, widget.priceTotal) : 0;

  bool get _canProceed {
    if (!_useResicoins) return _primaryMethod != null;
    if (_resicoinsBalance >= widget.priceTotal) return true;
    return _primaryMethod != null;
  }

  void _onConfirm() {
    final String method;
    final int coinsUsed = _coinsToUse;

    if (!_useResicoins) {
      method = _primaryMethod ?? 'Cash';
    } else if (_resicoinsBalance >= widget.priceTotal) {
      method = 'ResiCoins';
    } else {
      method = 'ResiCoins+${_primaryMethod ?? 'Cash'}';
    }
    widget.onSelect(method, coinsUsed);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom +
                MediaQuery.of(context).padding.bottom,
      ),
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
                        Text('Pilih Metode Pembayaran',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A))),
                        SizedBox(height: 4),
                        Text('Pilih bagaimana Anda ingin membayar penjemputan ini.',
                            style: TextStyle(fontSize: 13, color: Color(0xFF888888), height: 1.45)),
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

            _buildSectionLabel(
              title: (_useResicoins && _remainingAfterCoins == 0)
                  ? 'Metode Pembayaran (Opsional)'
                  : 'Metode Pembayaran',
              subtitle: (_useResicoins && _remainingAfterCoins > 0)
                  ? 'Melunasi Rp${_formatRupiah(_remainingAfterCoins)} dari metode lain.'
                  : 'Pilih metode pembayaran utama Anda.',
            ),
            const SizedBox(height: 8),
            const Divider(height: 1, thickness: 1, color: Color(0xFFE8E8E8)),
            ..._primaryMethods.map((option) {
              final bool isActive = _primaryMethod == option.label;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildPrimaryRow(option: option, isActive: isActive),
                  if (option != _primaryMethods.last)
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
                isEnabled: _canProceed,
                onPressed: _onConfirm,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResiCoinsSection() {
    final bool hasSufficient    = _resicoinsBalance >= widget.priceTotal;
    final bool showInsufficient = _useResicoins && !hasSufficient;
    final bool showSufficient   = _useResicoins && hasSufficient;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: _isLoadingBalance ? null : () => setState(() => _useResicoins = !_useResicoins),
          splashColor: const Color(0x0A5DA1D2),
          highlightColor: const Color(0x055DA1D2),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: _useResicoins ? const Color(0xFFF0F7FF) : Colors.transparent,
              border: Border(left: BorderSide(color: _useResicoins ? _kBlue : Colors.transparent, width: 3)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(21, 16, 24, 16),
              child: Row(
                children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: _useResicoins ? const Color(0xFFDDEEF9) : const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.toll_rounded,
                      size: 24,
                      color: _useResicoins ? _kBlue : Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ResiCoins',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: _useResicoins ? FontWeight.w700 : FontWeight.w500,
                            color: _useResicoins ? const Color(0xFF1A1A1A) : const Color(0xFF3A3A3A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (_isLoadingBalance)
                          Text('Memuat saldo...', style: TextStyle(fontSize: 12, color: Colors.grey.shade500))
                        else
                          Text(
                            'Saldo: $_resicoinsBalance koin (Rp${_formatRupiah(_resicoinsBalance)})',
                            style: TextStyle(
                              fontSize: 12,
                              color: showInsufficient ? const Color(0xFFE57373) : (_useResicoins ? _kBlue : const Color(0xFF888888)),
                            ),
                          ),
                        if (showInsufficient) ...[
                          const SizedBox(height: 3),
                          Text(
                            'Sisa yang harus dibayar: Rp${_formatRupiah(_remainingAfterCoins)}. Pilih metode pembayaran lain untuk digabung',
                            style: const TextStyle(fontSize: 11, color: Color(0xFFE57373), height: 1.35),
                          ),
                        ] else if (showSufficient) ...[
                          const SizedBox(height: 3),
                          const Text(
                            'Pesanan dibayar penuh dengan ResiCoins ✓',
                            style: TextStyle(fontSize: 11, color: Color(0xFF66B054), height: 1.35),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 42, height: 24,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: _useResicoins ? _kBlue : Colors.grey.shade300,
                    ),
                    child: Stack(
                      children: [
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeInOut,
                          left: _useResicoins ? 20 : 2,
                          top: 2,
                          child: Container(
                            width: 20, height: 20,
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
        )
      ],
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

  Widget _buildPrimaryRow({required _PaymentOption option, required bool isActive}) {
    return InkWell(
      onTap: () => setState(() {
        _primaryMethod = isActive ? null : option.label;
      }),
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

  String _formatRupiah(int price) {
    if (price == 0) return '0';
    final s      = price.toString();
    final buf    = StringBuffer();
    final offset = s.length % 3;
    for (int i = 0; i < s.length; i++) {
      if (i != 0 && (i - offset) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _PaymentOption {
  const _PaymentOption({required this.label, required this.icon, this.subLabel = ''});
  final String   label;
  final IconData icon;
  final String   subLabel;
}




