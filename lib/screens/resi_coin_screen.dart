import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/level_service.dart';
import '../widgets/resika_page_header.dart';
import 'transfer_resicoin_screen.dart';
import 'voucher_screen.dart';

// Token warna konsisten dengan Design System
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Layar saldo, breakdown per kategori, dan riwayat transaksi ResiCoin
// Data saldo dan breakdown dibaca dari collection users (denormalisasi).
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

  @override
  void initState() {
    super.initState();
    _startUserStream();
    _fetchTransactions();
  }

  @override
  void dispose() {
    _userSub?.cancel();
    super.dispose();
  }

  // Memantau saldo dan breakdown secara realtime dari dokumen users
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
                _userData        = doc.data();
                _isFetchingUser  = false;
              });
              // Sinkronkan recycling_level jika eco_score berubah
              final score  = (_userData?['eco_score']        as num?)?.toInt() ?? 0;
              final stored = (_userData?['recycling_level']   as num?)?.toInt() ?? 1;
              LevelService.syncLevelIfChanged(
                ecoScore          : score,
                currentStoredLevel: stored,
              );
            }
          },
          onError: (e) {
            debugPrint('ResiCoinScreen: user stream error -- ');
            if (mounted) setState(() => _isFetchingUser = false);
          },
        );
  }

  // Fetch riwayat transaksi ResiCoin milik pengguna ini
  Future<void> _fetchTransactions() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _isFetchingHistory = false);
      return;
    }

    try {
      final snap = await FirebaseFirestore.instance
          .collection('resicoin_transactions')
          .where('user_id', isEqualTo: uid)
          .orderBy('created_at', descending: true)
          .limit(30)
          .get();

      if (mounted) {
        setState(() {
          _transactions      = snap.docs.map((d) => d.data()).toList();
          _isFetchingHistory = false;
        });
      }
    } catch (e) {
      // Jika belum ada transaksi atau index belum dibuat, tampilkan kosong
      debugPrint('ResiCoinScreen: fetch transactions error -- ');
      if (mounted) setState(() => _isFetchingHistory = false);
    }
  }

  // ─── Helper ────────────────────────────────────────────────────────────────

  int get _balance =>
      (_userData?['resicoin_balance'] as num?)?.toInt() ?? 0;

  int get _ecoScore =>
      (_userData?['eco_score'] as num?)?.toInt() ?? 0;

  int get _storedLevel =>
      (_userData?['recycling_level'] as num?)?.toInt() ?? 1;

  Map<String, dynamic> get _breakdown {
    final raw = _userData?['recycling_breakdown'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return {};
  }

  // Label dan ikon per tipe transaksi sesuai Database Schema
  ({String label, IconData icon, bool isCredit}) _txMeta(String type) {
    switch (type) {
      case 'earn_recycling':
        return (label: 'Daur Ulang Disetujui', icon: Icons.recycling, isCredit: true);
      case 'redeem_voucher':
        return (label: 'Tukar Voucher', icon: Icons.card_giftcard, isCredit: false);
      case 'transfer_out':
        return (label: 'Transfer Keluar', icon: Icons.send, isCredit: false);
      case 'transfer_in':
        return (label: 'Transfer Masuk', icon: Icons.move_to_inbox, isCredit: true);
      default:
        return (label: type, icon: Icons.toll, isCredit: true);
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
                        await _fetchTransactions();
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

                            // ── Level Card ─────────────────────────────────────
                            _LevelCard(
                              ecoScore   : _ecoScore,
                              storedLevel: _storedLevel,
                            ),

                            const SizedBox(height: 28),

                            // ── Breakdown per Kategori ────────────────────────
                            if (_breakdown.isNotEmpty) ...[
                              const Text(
                                'Kontribusi Daur Ulang',
                                style: TextStyle(
                                  fontSize  : 15,
                                  fontWeight: FontWeight.w700,
                                  color     : Color(0xFF1A1A1A),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _BreakdownGrid(breakdown: _breakdown),
                              const SizedBox(height: 28),
                            ],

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
                              _EmptyTransactions()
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

// ─── _LevelCard ───────────────────────────────────────────────────────────────

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.ecoScore, required this.storedLevel});
  final int ecoScore;
  final int storedLevel;

  @override
  Widget build(BuildContext context) {
    final lvl      = LevelService.getLevelForScore(ecoScore);
    final progress = LevelService.getProgressToNextLevel(ecoScore);
    final needed   = LevelService.scoreNeededForNextLevel(ecoScore);
    final isMax    = storedLevel >= kLevels.length;

    return Container(
      padding   : const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border      : Border.all(color: lvl.color.withValues(alpha: 0.25), width: 1.2),
        boxShadow   : [
          BoxShadow(
            color     : lvl.color.withValues(alpha: 0.08),
            blurRadius: 10,
            offset    : const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width : 40, height: 40,
                decoration: BoxDecoration(
                  color       : lvl.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(lvl.icon, size: 22, color: lvl.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lvl.label,
                      style: TextStyle(
                        fontSize  : 14,
                        fontWeight: FontWeight.w700,
                        color     : lvl.color,
                      ),
                    ),
                    Text(
                      lvl.description,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
                    ),
                  ],
                ),
              ),
              Container(
                padding   : const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color       : lvl.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Lv.$storedLevel',
                  style: TextStyle(
                    fontSize  : 12,
                    fontWeight: FontWeight.w700,
                    color     : lvl.color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Progress bar
          Row(
            children: [
              const Text('Eco Score', style: TextStyle(fontSize: 11, color: Color(0xFF888888))),
              const Spacer(),
              Text(
                '$ecoScore poin',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: lvl.color),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value           : progress,
              minHeight       : 8,
              backgroundColor : const Color(0xFFE8E8E8),
              valueColor      : AlwaysStoppedAnimation<Color>(lvl.color),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isMax
                ? 'Level maksimum tercapai!'
                : 'Butuh $needed poin lagi untuk naik level',
            style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
          ),
        ],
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
        borderRadius: BorderRadius.circular(20),
        boxShadow   : [
          BoxShadow(
            color      : _kBlue.withValues(alpha: 0.30),
            blurRadius : 18,
            offset     : const Offset(0, 8),
          ),
        ],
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
          const SizedBox(height: 20),
          Container(
            padding   : const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color       : Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Daur ulang untuk menambah koin',
              style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── _BreakdownGrid ───────────────────────────────────────────────────────────

class _BreakdownGrid extends StatelessWidget {
  const _BreakdownGrid({required this.breakdown});
  final Map<String, dynamic> breakdown;

  static const Map<String, IconData> _icons = {
    'plastic'   : Icons.local_drink,
    'paper'     : Icons.description,
    'cardboard' : Icons.inventory_2,
    'glass'     : Icons.wine_bar,
    'metal'     : Icons.hardware,
    'electronic': Icons.electrical_services,
    'textile'   : Icons.checkroom,
  };

  static const Map<String, String> _labels = {
    'plastic'   : 'Plastik',
    'paper'     : 'Kertas',
    'cardboard' : 'Kardus',
    'glass'     : 'Kaca',
    'metal'     : 'Logam',
    'electronic': 'Elektronik',
    'textile'   : 'Tekstil',
  };

  @override
  Widget build(BuildContext context) {
    final entries = breakdown.entries.where((e) => (e.value as num?) != null && (e.value as num) > 0).toList();

    return Wrap(
      spacing   : 10,
      runSpacing: 10,
      children  : entries.map((e) {
        final key   = e.key.toLowerCase();
        final count = (e.value as num).toInt();
        return Container(
          padding   : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color       : const Color(0xFFF0F8FF),
            borderRadius: BorderRadius.circular(12),
            border      : Border.all(color: _kBlue.withValues(alpha: 0.20), width: 1.2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_icons[key] ?? Icons.recycling, size: 18, color: _kBlue),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _labels[key] ?? e.key,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
                  ),
                  Text(
                    '$count item',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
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
              'Mulai daur ulang untuk mendapatkan ResiCoin pertamamu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF888888), height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
