import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/resika_page_header.dart';

// Token warna konsisten dengan Design System
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Layar penukaran ResiCoin dengan voucher dari master data collection `vouchers`
// Alur: tampilkan daftar voucher aktif → pengguna pilih → konfirmasi → Firestore Transaction
// Wave 2: Ganti Transaction client-side dengan Cloud Function `redeemVoucher`
class VoucherScreen extends StatefulWidget {
  const VoucherScreen({super.key});

  @override
  State<VoucherScreen> createState() => _VoucherScreenState();
}

class _VoucherScreenState extends State<VoucherScreen> {
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _vouchers = [];
  int  _senderBalance = 0;
  bool _isLoading     = true;
  bool _isRedeeming   = false;
  String? _redeemingId;

  // Stream saldo realtime — konsisten dengan ResiCoinScreen
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;

  @override
  void initState() {
    super.initState();
    _startBalanceStream();
    _loadVouchers();
  }

  @override
  void dispose() {
    _userSub?.cancel();
    super.dispose();
  }

  // ─── Stream saldo realtime ──────────────────────────────────────────────────

  // Memantau saldo secara realtime agar selalu sinkron dengan Firestore
  void _startBalanceStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _userSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen(
          (doc) {
            if (mounted) {
              setState(() {
                _senderBalance =
                    (doc.data()?['resicoin_balance'] as num?)?.toInt() ?? 0;
              });
            }
          },
          onError: (e) => debugPrint('VoucherScreen: balance stream error -- $e'),
        );
  }

  // ─── Load Voucher ─────────────────────────────────────────────────────────

  // Load daftar voucher aktif (one-shot, di-refresh setelah redemption)
  Future<void> _loadVouchers() async {
    setState(() => _isLoading = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('vouchers')
          .where('is_active', isEqualTo: true)
          .orderBy('coin_cost')
          .get();
      if (!mounted) return;
      setState(() => _vouchers = snap.docs);
    } catch (e) {
      debugPrint('VoucherScreen: voucher load error -- $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ─── Tukar Voucher ─────────────────────────────────────────────────────────

  Future<void> _redeemVoucher(Map<String, dynamic> voucher, String voucherId) async {
    final cost = (voucher['coin_cost'] as num?)?.toInt() ?? 0;
    if (_senderBalance < cost || _isRedeeming) return;

    final confirmed = await _showConfirmDialog(voucher, cost);
    if (!confirmed) return;

    setState(() {
      _isRedeeming  = true;
      _redeemingId  = voucherId;
    });

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('Sesi tidak valid.');

      final db = FirebaseFirestore.instance;

      await db.runTransaction((tx) async {
        final userRef    = db.collection('users').doc(uid);
        final voucherRef = db.collection('vouchers').doc(voucherId);

        final userSnap    = await tx.get(userRef);
        final voucherSnap = await tx.get(voucherRef);

        final currentBalance = (userSnap.data()?['resicoin_balance'] as num?)?.toInt() ?? 0;
        final stock          = (voucherSnap.data()?['stock'] as num?)?.toInt() ?? 0;

        if (currentBalance < cost) throw Exception('Saldo tidak mencukupi.');
        if (stock <= 0)            throw Exception('Stok voucher habis.');

        // Kurangi saldo pengguna
        tx.update(userRef, {
          'resicoin_balance': currentBalance - cost,
          'updated_at'      : FieldValue.serverTimestamp(),
        });

        // Kurangi stok voucher
        tx.update(voucherRef, {
          'stock'     : stock - 1,
          'updated_at': FieldValue.serverTimestamp(),
        });

        // Catat di resicoin_transactions
        final txRef = db.collection('resicoin_transactions').doc();
        tx.set(txRef, {
          'user_id'   : uid,
          'type'      : 'redeem_voucher',
          'amount'    : cost,
          'voucher_id': voucherId,
          'status'    : 'completed',
          'created_at': FieldValue.serverTimestamp(),
        });

        // Catat di used_vouchers pengguna
        final usedRef = db.collection('users').doc(uid).collection('used_vouchers').doc();
        tx.set(usedRef, {
          'voucher_id' : voucherId,
          'voucher_name': voucher['name'],
          'coin_cost'  : cost,
          'redeemed_at': FieldValue.serverTimestamp(),
          'code'       : voucher['code'] ?? '',
        });
      });

      if (!mounted) return;
      setState(() {
        _isRedeeming = false;
        _redeemingId = null;
        _senderBalance -= cost;
      });

      _showSuccessSheet(voucher);
    } catch (e) {
      if (!mounted) return;
      debugPrint('VoucherScreen: redeem error -- $e');
      setState(() {
        _isRedeeming = false;
        _redeemingId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content        : Text('Penukaran gagal: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red.shade600,
          behavior       : SnackBarBehavior.floating,
          shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<bool> _showConfirmDialog(Map<String, dynamic> voucher, int cost) async {
    final name = voucher['name'] as String? ?? 'Voucher';
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape  : RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title  : const Text('Tukar Voucher?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            content: Text(
              'Tukarkan $cost koin untuk mendapatkan "$name"?',
              style: const TextStyle(fontSize: 14, color: Color(0xFF555555)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child    : const Text('Batal', style: TextStyle(color: Color(0xFF888888))),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child    : Text('Tukar', style: TextStyle(color: _kBlue, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showSuccessSheet(Map<String, dynamic> voucher) {
    final name = voucher['name'] as String? ?? 'Voucher';
    final code = voucher['code'] as String? ?? '';

    showModalBottomSheet<void>(
      context        : context,
      isDismissible  : false,
      enableDrag     : false,
      backgroundColor: Colors.white,
      shape          : const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width : 56, height: 56,
              decoration: BoxDecoration(
                gradient    : const LinearGradient(colors: [_kBlue, _kGreen]),
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(Icons.card_giftcard, color: Colors.white, size: 30),
            ),
            const SizedBox(height: 20),
            const Text(
              'Voucher Berhasil Ditukar!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
            ),
            const SizedBox(height: 8),
            Text(
              name,
              style: const TextStyle(fontSize: 14, color: Color(0xFF555555)),
            ),
            if (code.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding   : const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color       : const Color(0xFFF0F8FF),
                  borderRadius: BorderRadius.circular(12),
                  border      : Border.all(color: _kBlue.withValues(alpha: 0.30), width: 1.2),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Kode Voucher',
                      style: TextStyle(fontSize: 12, color: Color(0xFF888888)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      code,
                      style: const TextStyle(
                        fontSize  : 22,
                        fontWeight: FontWeight.bold,
                        color     : _kBlue,
                        letterSpacing: 3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            const Text(
              'Kode voucher tersimpan di riwayat akun kamu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFF888888), height: 1.5),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                   _loadVouchers(); // refresh stok voucher (saldo auto-update via stream)
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kBlue,
                  foregroundColor: Colors.white,
                  shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation      : 0,
                ),
                child: const Text('Selesai', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              ),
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
                title        : 'Tukar Voucher',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),

            if (_isLoading)
              const Expanded(
                child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
              )
            else
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadVouchers,
                  child    : CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // ── Banner Saldo ──────────────────────────────
                              Container(
                                width  : double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  gradient    : const LinearGradient(colors: [_kBlue, _kGreen]),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.toll_rounded, color: Colors.white, size: 22),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Saldo Saya',
                                          style: TextStyle(fontSize: 12, color: Colors.white70),
                                        ),
                                        Text(
                                          '$_senderBalance koin',
                                          style: const TextStyle(
                                            fontSize  : 18,
                                            fontWeight: FontWeight.bold,
                                            color     : Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 24),

                              const Text(
                                'Voucher Tersedia',
                                style: TextStyle(
                                  fontSize  : 15,
                                  fontWeight: FontWeight.w700,
                                  color     : Color(0xFF1A1A1A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Tukarkan koin hasil daur ulang kamu dengan voucher menarik.',
                                style: TextStyle(fontSize: 12, color: Color(0xFF888888)),
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),

                      if (_vouchers.isEmpty)
                        const SliverFillRemaining(
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.card_giftcard_outlined, size: 48, color: Color(0xFFCCCCCC)),
                                SizedBox(height: 12),
                                Text(
                                  'Belum ada voucher tersedia',
                                  style: TextStyle(fontSize: 14, color: Color(0xFF888888)),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                          sliver : SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (_, i) {
                                final doc     = _vouchers[i];
                                final voucher = doc.data();
                                return _VoucherCard(
                                  voucher    : voucher,
                                  voucherId  : doc.id,
                                  userBalance: _senderBalance,
                                  isRedeeming: _isRedeeming && _redeemingId == doc.id,
                                  onRedeem   : () => _redeemVoucher(voucher, doc.id),
                                );
                              },
                              childCount: _vouchers.length,
                            ),
                          ),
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

// ─── _VoucherCard ─────────────────────────────────────────────────────────────

class _VoucherCard extends StatelessWidget {
  const _VoucherCard({
    required this.voucher,
    required this.voucherId,
    required this.userBalance,
    required this.isRedeeming,
    required this.onRedeem,
  });

  final Map<String, dynamic> voucher;
  final String     voucherId;
  final int        userBalance;
  final bool       isRedeeming;
  final VoidCallback onRedeem;

  @override
  Widget build(BuildContext context) {
    final name      = voucher['name']      as String? ?? 'Voucher';
    final desc      = voucher['description'] as String? ?? '';
    final cost      = (voucher['coin_cost'] as num?)?.toInt() ?? 0;
    final stock     = (voucher['stock']    as num?)?.toInt() ?? 0;
    final canAfford = userBalance >= cost;
    final hasStock  = stock > 0;
    final enabled   = canAfford && hasStock && !isRedeeming;

    return Container(
      margin    : const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border      : Border.all(
          color: enabled ? _kBlue.withValues(alpha: 0.20) : const Color(0xFFE8E8E8),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color     : Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset    : const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Ikon voucher
            Container(
              width : 50, height: 50,
              decoration: BoxDecoration(
                gradient    : enabled
                    ? const LinearGradient(colors: [_kBlue, _kGreen])
                    : null,
                color       : enabled ? null : const Color(0xFFF0F0F0),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.card_giftcard,
                size : 26,
                color: enabled ? Colors.white : const Color(0xFFCCCCCC),
              ),
            ),
            const SizedBox(width: 14),

            // Info voucher
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize  : 14,
                      fontWeight: FontWeight.w700,
                      color     : enabled ? const Color(0xFF1A1A1A) : const Color(0xFFAAAAAA),
                    ),
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      maxLines : 2,
                      overflow : TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF888888), height: 1.4),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.toll_rounded, size: 14, color: _kBlue),
                      const SizedBox(width: 4),
                      Text(
                        '$cost koin',
                        style: const TextStyle(
                          fontSize  : 13,
                          fontWeight: FontWeight.w600,
                          color     : _kBlue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Stok: $stock',
                        style: TextStyle(
                          fontSize: 11,
                          color   : hasStock ? const Color(0xFF888888) : const Color(0xFFE57373),
                        ),
                      ),
                    ],
                  ),
                  if (!canAfford && hasStock)
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Text(
                        'Koin tidak mencukupi',
                        style: TextStyle(fontSize: 11, color: Color(0xFFE57373)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Tombol tukar
            isRedeeming
                ? const SizedBox(
                    width : 22, height: 22,
                    child : CircularProgressIndicator(strokeWidth: 2),
                  )
                : ElevatedButton(
                    onPressed: enabled ? onRedeem : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: enabled ? _kGreen : const Color(0xFFE0E0E0),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFE0E0E0),
                      disabledForegroundColor: const Color(0xFFAAAAAA),
                      shape    : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                      padding  : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    child: const Text('Tukar'),
                  ),
          ],
        ),
      ),
    );
  }
}
