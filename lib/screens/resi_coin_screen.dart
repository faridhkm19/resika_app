import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/resika_page_header.dart';
import 'transfer_resicoin_screen.dart';
import 'voucher_screen.dart';

// Token warna konsisten dengan Design System
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Layar saldo dan riwayat transaksi ResiCoin.
// Data saldo dibaca dari collection users.
// Riwayat transaksi dibaca dari collection resicoin_transactions.
class ResiCoinScreen extends StatefulWidget {
  const ResiCoinScreen({super.key});

  @override
  State<ResiCoinScreen> createState() => _ResiCoinScreenState();
}

class _ResiCoinScreenState extends State<ResiCoinScreen> {
  Map<String, dynamic>? _userData;
  List<Map<String, dynamic>> _transactions = [];
  bool _isFetchingUser    = true;
  bool _isFetchingHistory = true;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?    _txSub;

  @override
  void initState() {
    super.initState();
    _startUserStream();
    _startTxStream();
  }

  @override
  void dispose() {
    _userSub?.cancel();
    _txSub?.cancel();
    super.dispose();
  }

  // Memantau saldo secara realtime dari dokumen users
  void _startUserStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _isFetchingUser = false);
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
                _userData       = doc.data();
                _isFetchingUser = false;
              });
            }
          },
          onError: (e) {
            debugPrint('ResiCoinScreen: user stream error -- $e');
            if (mounted) setState(() => _isFetchingUser = false);
          },
        );
  }

  // Memantau riwayat transaksi ResiCoin secara realtime.
  // Sorting dilakukan di sisi client agar tidak memerlukan composite index
  // di Firestore (yang dapat menyebabkan query gagal silent tanpa index).
  void _startTxStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _isFetchingHistory = false);
      return;
    }

    _txSub = FirebaseFirestore.instance
        .collection('resicoin_transactions')
        .where('user_id', isEqualTo: uid)
        .limit(50)
        .snapshots()
        .listen(
          (snap) {
            if (mounted) {
              // Urutkan descending berdasarkan created_at di sisi client
              final docs = snap.docs.map((d) => d.data()).toList()
                ..sort((a, b) {
                  final aTs = a['created_at'] as Timestamp?;
                  final bTs = b['created_at'] as Timestamp?;
                  if (aTs == null && bTs == null) return 0;
                  if (aTs == null) return 1;   // null ke bawah
                  if (bTs == null) return -1;
                  return bTs.compareTo(aTs);   // terbaru di atas
                });
              setState(() {
                _transactions      = docs;
                _isFetchingHistory = false;
              });
            }
          },
          onError: (e) {
            debugPrint('ResiCoinScreen: tx stream error -- $e');
            if (mounted) setState(() => _isFetchingHistory = false);
          },
        );
  }

  // ─── Helper ────────────────────────────────────────────────────────────────

  int get _balance =>
      (_userData?['resicoin_balance'] as num?)?.toInt() ?? 0;

  // Label dan ikon per tipe transaksi sesuai Database Schema
  ({String label, IconData icon, bool isCredit}) _txMeta(String type) {
    switch (type) {
      // ── Kredit (pemasukan) ─────────────────────────────────────────────
      case 'earn_recycling':
        return (label: 'Daur Ulang',     icon: Icons.recycling,              isCredit: true);
      case 'transfer_in':
        return (label: 'Transfer Masuk',         icon: Icons.move_to_inbox,          isCredit: true);
      case 'earn_pickup':
        return (label: 'Penjemputan',     icon: Icons.local_shipping_rounded, isCredit: true);
      // ── Debit (pengeluaran) ────────────────────────────────────────────────
      case 'spend_pickup':
        return (label: 'Pembayaran Penjemputan', icon: Icons.shopping_bag_rounded,   isCredit: false);
      case 'redeem_voucher':
        return (label: 'Tukar Voucher',          icon: Icons.card_giftcard,          isCredit: false);
      case 'transfer_out':
        return (label: 'Transfer Keluar',        icon: Icons.send,                   isCredit: false);
      default:
        return (label: type, icon: Icons.toll_rounded, isCredit: true);
    }
  }

  String _formatDate(dynamic ts) {
    if (ts == null) return '';
    if (ts is Timestamp) {
      final dt     = ts.toDate();
      final months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    }
    return '';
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
                title        : 'ResiCoins',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),

            Expanded(
              child: _isFetchingUser
                  ? const Center(child: CircularProgressIndicator(strokeWidth: 2.5))
                  : RefreshIndicator(
                      onRefresh: () async {
                        // Transaksi sudah realtime; pull-to-refresh tetap tersedia
                        // untuk memicu user stream ulang jika diperlukan.
                      },
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            // ── Kartu Saldo ───────────────────────────────────
                            _BalanceCard(balance: _balance),

                            const SizedBox(height: 16),

                            // ── Tombol Aksi Cepat ─────────────────────────────
                            Row(
                              children: [
                                Expanded(
                                  child: _ActionButton(
                                    icon : Icons.card_giftcard_outlined,
                                    label: 'Tukar Voucher',
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => const VoucherScreen()),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _ActionButton(
                                    icon : Icons.send_outlined,
                                    label: 'Transfer',
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => const TransferResiCoinScreen()),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 28),

                            // ── Riwayat Transaksi ─────────────────────────────
                            const Text(
                              'Riwayat Transaksi',
                              style: TextStyle(
                                fontSize  : 15,
                                fontWeight: FontWeight.w700,
                                color     : Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 12),

                            if (_isFetchingHistory)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.only(top: 24),
                                  child: CircularProgressIndicator(strokeWidth: 2.5),
                                ),
                              )
                            else if (_transactions.isEmpty)
                              const _EmptyTransactions()
                            else
                              ListView.separated(
                                shrinkWrap    : true,
                                physics       : const NeverScrollableScrollPhysics(),
                                itemCount     : _transactions.length,
                                separatorBuilder: (_, index) => const Divider(height: 1, color: Color(0xFFE8E8E8)),
                                itemBuilder   : (_, i) {
                                  final tx   = _transactions[i];
                                  final meta = _txMeta(tx['type'] as String? ?? '');
                                  return _TransactionTile(
                                    icon    : meta.icon,
                                    label   : meta.label,
                                    amount  : (tx['amount'] as num?)?.toInt() ?? 0,
                                    isCredit: meta.isCredit,
                                    date    : _formatDate(tx['created_at']),
                                    status  : tx['status'] as String? ?? '',
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── _ActionButton ────────────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData     icon;
  final String       label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding   : const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color       : const Color(0xFFF0F8FF),
          borderRadius: BorderRadius.circular(14),
          border      : Border.all(color: _kBlue.withValues(alpha: 0.20), width: 1.2),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: _kBlue),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize  : 12,
                fontWeight: FontWeight.w600,
                color     : Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── _BalanceCard ─────────────────────────────────────────────────────────────

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance});
  final int balance;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient    : const LinearGradient(
          colors: [_kBlue, _kGreen],
          begin : Alignment.topLeft,
          end   : Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20)
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding   : const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color       : Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.toll_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              const Text(
                'Saldo ResiCoin',
                style: TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '$balance',
            style: const TextStyle(
              fontSize  : 42,
              fontWeight: FontWeight.bold,
              color     : Colors.white,
              height    : 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'koin',
            style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.80)),
          ),
        ],
      ),
    );
  }
}

// ─── _TransactionTile ─────────────────────────────────────────────────────────

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.icon,
    required this.label,
    required this.amount,
    required this.isCredit,
    required this.date,
    required this.status,
  });

  final IconData icon;
  final String   label;
  final int      amount;
  final bool     isCredit;
  final String   date;
  final String   status;

  @override
  Widget build(BuildContext context) {
    final color  = isCredit ? _kGreen : const Color(0xFFE57373);
    final prefix = isCredit ? '+' : '-';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width     : 42,
            height    : 42,
            decoration: BoxDecoration(
              color       : isCredit
                  ? _kGreen.withValues(alpha: 0.10)
                  : const Color(0xFFE57373).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
                ),
                const SizedBox(height: 2),
                Text(
                  date,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$prefix$amount koin',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color),
              ),
              if (status == 'failed')
                const Text('Gagal', style: TextStyle(fontSize: 11, color: Color(0xFFE57373))),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── _EmptyTransactions ───────────────────────────────────────────────────────

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          children: [
            Container(
              padding   : const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color       : const Color(0xFFF0F8FF),
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(Icons.toll_outlined, size: 36, color: _kBlue),
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum ada transaksi',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
            ),
            const SizedBox(height: 6),
            const Text(
              'Selesaikan penjemputan atau daur ulang\nuntuk mendapatkan ResiCoin pertamamu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF888888), height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
