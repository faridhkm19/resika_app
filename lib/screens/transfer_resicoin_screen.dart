import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';

// Token warna konsisten dengan Design System
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Layar transfer ResiCoin ke pengguna lain berdasarkan nomor HP
// Alur: cari penerima via HP → tampilkan preview → konfirmasi → panggil Cloud Function
// Cloud Function transferResiCoin menggunakan Firestore Transaction agar atomik
class TransferResiCoinScreen extends StatefulWidget {
  const TransferResiCoinScreen({super.key});

  @override
  State<TransferResiCoinScreen> createState() => _TransferResiCoinScreenState();
}

class _TransferResiCoinScreenState extends State<TransferResiCoinScreen> {
  final TextEditingController _phoneController  = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  // Data penerima yang ditemukan setelah pencarian
  Map<String, dynamic>? _recipientData;
  String?               _recipientUid;

  // Saldo pengirim dari Firestore
  int _senderBalance = 0;

  bool _isSearching   = false;
  bool _isTransfering = false;
  bool _searchDone    = false;
  String _searchError = '';

  @override
  void initState() {
    super.initState();
    _loadSenderBalance();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  // ─── Saldo Pengirim ────────────────────────────────────────────────────────

  Future<void> _loadSenderBalance() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (mounted) {
        setState(() {
          _senderBalance = (doc.data()?['resicoin_balance'] as num?)?.toInt() ?? 0;
        });
      }
    } catch (e) {
      debugPrint('TransferResiCoinScreen: gagal load saldo -- $e');
    }
  }

  // ─── Cari Penerima ─────────────────────────────────────────────────────────

  Future<void> _searchRecipient() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) return;

    final myUid = FirebaseAuth.instance.currentUser?.uid;

    setState(() {
      _isSearching   = true;
      _recipientData = null;
      _recipientUid  = null;
      _searchDone    = false;
      _searchError   = '';
    });

    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('phone_number', isEqualTo: phone)
          .limit(1)
          .get();

      if (!mounted) return;

      if (snap.docs.isEmpty) {
        setState(() {
          _isSearching = false;
          _searchDone  = true;
          _searchError = 'Pengguna dengan nomor HP ini tidak ditemukan.';
        });
        return;
      }

      final doc = snap.docs.first;
      if (doc.id == myUid) {
        setState(() {
          _isSearching = false;
          _searchDone  = true;
          _searchError = 'Tidak dapat mentransfer ke akun sendiri.';
        });
        return;
      }

      setState(() {
        _isSearching   = false;
        _searchDone    = true;
        _recipientData = doc.data();
        _recipientUid  = doc.id;
      });
    } catch (e) {
      if (!mounted) return;
      debugPrint('TransferResiCoinScreen: search error -- $e');
      setState(() {
        _isSearching = false;
        _searchDone  = true;
        _searchError = 'Gagal mencari pengguna. Periksa koneksi internet Anda.';
      });
    }
  }

  // ─── Validasi Form ─────────────────────────────────────────────────────────

  bool get _isFormValid {
    if (_recipientUid == null) return false;
    final amount = int.tryParse(_amountController.text.trim()) ?? 0;
    return amount > 0 && amount <= _senderBalance;
  }

  // ─── Eksekusi Transfer ─────────────────────────────────────────────────────

  // Memanggil Cloud Function transferResiCoin yang menggunakan Firestore Transaction
  // agar pengurangan saldo pengirim dan penambahan saldo penerima bersifat atomik
  Future<void> _executeTransfer() async {
    if (!_isFormValid || _isTransfering) return;

    final amount = int.parse(_amountController.text.trim());
    final confirm = await _showConfirmDialog(amount);
    if (!confirm) return;

    setState(() => _isTransfering = true);

    try {
      final senderUid = FirebaseAuth.instance.currentUser?.uid;
      if (senderUid == null) throw Exception('Sesi tidak valid.');

      // Wave 1: Cloud Function belum di-deploy, eksekusi Firestore Transaction langsung di client
      // Wave 2: Ganti dengan panggilan ke Cloud Function `transferResiCoin`
      final db = FirebaseFirestore.instance;
      await db.runTransaction((tx) async {
        final senderRef    = db.collection('users').doc(senderUid);
        final recipientRef = db.collection('users').doc(_recipientUid);

        final senderSnap    = await tx.get(senderRef);
        final recipientSnap = await tx.get(recipientRef);

        final currentSenderBalance    = (senderSnap.data()?['resicoin_balance'] as num?)?.toInt() ?? 0;
        final currentRecipientBalance = (recipientSnap.data()?['resicoin_balance'] as num?)?.toInt() ?? 0;

        if (currentSenderBalance < amount) {
          throw Exception('Saldo tidak mencukupi.');
        }

        tx.update(senderRef, {
          'resicoin_balance': currentSenderBalance - amount,
          'updated_at'      : FieldValue.serverTimestamp(),
        });
        tx.update(recipientRef, {
          'resicoin_balance': currentRecipientBalance + amount,
          'updated_at'      : FieldValue.serverTimestamp(),
        });

        // Catat transaksi keluar untuk pengirim
        final txOutRef = db.collection('resicoin_transactions').doc();
        tx.set(txOutRef, {
          'user_id'    : senderUid,
          'type'       : 'transfer_out',
          'amount'     : amount,
          'ref_user_id': _recipientUid,
          'status'     : 'completed',
          'created_at' : FieldValue.serverTimestamp(),
        });

        // Catat transaksi masuk untuk penerima
        final txInRef = db.collection('resicoin_transactions').doc();
        tx.set(txInRef, {
          'user_id'    : _recipientUid,
          'type'       : 'transfer_in',
          'amount'     : amount,
          'ref_user_id': senderUid,
          'status'     : 'completed',
          'created_at' : FieldValue.serverTimestamp(),
        });
      });

      if (!mounted) return;
      setState(() {
        _isTransfering = false;
        _senderBalance -= amount;
      });
      _showSuccessSheet(amount);
    } catch (e) {
      if (!mounted) return;
      debugPrint('TransferResiCoinScreen: transfer error -- $e');
      setState(() => _isTransfering = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content        : Text('Transfer gagal: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red.shade600,
          behavior       : SnackBarBehavior.floating,
          shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<bool> _showConfirmDialog(int amount) async {
    final name = _recipientData?['full_name'] as String? ?? 'Pengguna';
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title          : const Text('Konfirmasi Transfer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            content        : Text(
              'Transfer $amount koin ke $name?',
              style: const TextStyle(fontSize: 14, color: Color(0xFF555555)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child    : const Text('Batal', style: TextStyle(color: Color(0xFF888888))),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child    : Text('Transfer', style: TextStyle(color: _kBlue, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showSuccessSheet(int amount) {
    final name = _recipientData?['full_name'] as String? ?? 'Pengguna';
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
              child: const Icon(Icons.check_rounded, color: Colors.white, size: 32),
            ),
            const SizedBox(height: 20),
            const Text(
              'Transfer Berhasil!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
            ),
            const SizedBox(height: 10),
            Text(
              '$amount koin berhasil dikirim ke $name.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, height: 1.6, color: Color(0xFF888888)),
            ),
            const SizedBox(height: 28),
            GradientContinueButton(
              label    : 'Selesai',
              isEnabled: true,
              onPressed: () {
                Navigator.of(context).pop(); // tutup sheet
                Navigator.of(context).pop(); // kembali ke halaman sebelumnya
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
                title        : 'Transfer ResiCoin',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // ── Info Saldo Pengirim ───────────────────────────────────
                    Container(
                      padding   : const EdgeInsets.all(16),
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

                    const SizedBox(height: 28),

                    // ── Cari Penerima ─────────────────────────────────────────
                    const Text(
                      'Nomor HP Penerima',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: ResikaTextField(
                            controller : _phoneController,
                            hintText   : 'Contoh: 08xxxxxxxxxx',
                            keyboardType: TextInputType.phone,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            onChanged  : (_) {
                              if (_searchDone) {
                                setState(() {
                                  _searchDone    = false;
                                  _recipientData = null;
                                  _recipientUid  = null;
                                  _searchError   = '';
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isSearching ? null : _searchRecipient,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _kBlue,
                              foregroundColor: Colors.white,
                              shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation      : 0,
                              padding        : const EdgeInsets.symmetric(horizontal: 16),
                            ),
                            child: _isSearching
                                ? const SizedBox(
                                    width : 18,
                                    height: 18,
                                    child : CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text('Cari', style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ],
                    ),

                    // ── Hasil Pencarian ───────────────────────────────────────
                    if (_searchDone && _searchError.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          _searchError,
                          style: const TextStyle(fontSize: 13, color: Color(0xFFE57373)),
                        ),
                      ),

                    if (_recipientData != null) ...[
                      const SizedBox(height: 14),
                      _RecipientCard(data: _recipientData!),
                    ],

                    if (_recipientUid != null) ...[
                      const SizedBox(height: 28),

                      // ── Jumlah Koin ───────────────────────────────────────────
                      const Text(
                        'Jumlah Koin',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                      ),
                      const SizedBox(height: 12),

                      ResikaTextField(
                        controller   : _amountController,
                        hintText     : 'Masukkan jumlah koin',
                        keyboardType : TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        onChanged    : (_) => setState(() {}),
                        suffix       : const Text(
                          'koin',
                          style: TextStyle(fontSize: 14, color: Color(0xFF888888), fontWeight: FontWeight.w500),
                        ),
                      ),

                      // Pesan saldo tidak cukup
                      Builder(builder: (_) {
                        final amount = int.tryParse(_amountController.text.trim()) ?? 0;
                        if (amount > _senderBalance && amount > 0) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Jumlah melebihi saldo ($_senderBalance koin).',
                              style: const TextStyle(fontSize: 13, color: Color(0xFFE57373)),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      }),

                      const SizedBox(height: 32),

                      _isTransfering
                          ? const Center(
                              child: SizedBox(
                                width : 28,
                                height: 28,
                                child : CircularProgressIndicator(strokeWidth: 2.5),
                              ),
                            )
                          : GradientContinueButton(
                              label    : 'Transfer Sekarang',
                              isEnabled: _isFormValid,
                              onPressed: _executeTransfer,
                            ),
                    ],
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

// ─── _RecipientCard ───────────────────────────────────────────────────────────

class _RecipientCard extends StatelessWidget {
  const _RecipientCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final name  = data['full_name'] as String? ?? 'Pengguna';
    final phone = data['phone_number'] as String? ?? '-';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';

    return Container(
      padding   : const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color       : const Color(0xFFF0F8FF),
        borderRadius: BorderRadius.circular(14),
        border      : Border.all(color: _kBlue.withValues(alpha: 0.25), width: 1.2),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius          : 22,
            backgroundColor : _kBlue.withValues(alpha: 0.15),
            child: Text(initial, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _kBlue)),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
              ),
              Text(
                phone,
                style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
              ),
            ],
          ),
          const Spacer(),
          const Icon(Icons.check_circle_rounded, color: _kGreen, size: 22),
        ],
      ),
    );
  }
}
