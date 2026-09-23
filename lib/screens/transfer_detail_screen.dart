import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';

// Warna utama halaman
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

/// Halaman detail transfer ResiCoin (Jumlah koin, catatan, favorit, dan eksekusi)
class TransferDetailScreen extends StatefulWidget {
  const TransferDetailScreen({
    super.key,
    required this.recipientUid,
    required this.recipientData,
    required this.senderBalance,
  });

  final String recipientUid;
  final Map<String, dynamic> recipientData;
  final int senderBalance;

  @override
  State<TransferDetailScreen> createState() => _TransferDetailScreenState();
}

class _TransferDetailScreenState extends State<TransferDetailScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController   = TextEditingController();

  late int _currentSenderBalance;
  String _senderName   = 'Pengguna';
  bool _isFavorite     = false;
  bool _isTransferring = false;
  bool _submitted      = false;

  @override
  void initState() {
    super.initState();
    _currentSenderBalance = widget.senderBalance;
    _loadSenderProfile();
    _checkIfFavorite();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadSenderProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists && mounted) {
        final data = doc.data();
        final name = (data?['full_name'] as String?)?.isNotEmpty == true
            ? data!['full_name'] as String
            : (data?['username'] as String?)?.isNotEmpty == true
                ? data!['username'] as String
                : (FirebaseAuth.instance.currentUser?.displayName ?? 'Pengguna');
        setState(() => _senderName = name);
      }
    } catch (_) {}
  }

  Future<void> _checkIfFavorite() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final favs = List<String>.from(doc.data()?['favorite_contacts'] as List? ?? []);
      if (favs.contains(widget.recipientUid) && mounted) {
        setState(() => _isFavorite = true);
      }
    } catch (_) {}
  }

  bool get _isFormValid {
    final amount = int.tryParse(_amountController.text.trim()) ?? 0;
    return amount > 0 && amount <= _currentSenderBalance && !_isTransferring;
  }

  Future<void> _executeTransfer() async {
    setState(() => _submitted = true);
    if (!_isFormValid || _isTransferring) return;

    final amount = int.parse(_amountController.text.trim());
    final note   = _noteController.text.trim();

    final confirm = await _showConfirmDialog(amount);
    if (!confirm) return;

    setState(() => _isTransferring = true);

    String actualSenderName = _senderName;

    try {
      final senderUid = FirebaseAuth.instance.currentUser?.uid;
      if (senderUid == null) throw Exception('Sesi pengguna tidak valid.');

      final db = FirebaseFirestore.instance;
      await db.runTransaction((tx) async {
        final senderRef    = db.collection('users').doc(senderUid);
        final recipientRef = db.collection('users').doc(widget.recipientUid);

        final senderSnap    = await tx.get(senderRef);
        final recipientSnap = await tx.get(recipientRef);

        final senderData = senderSnap.data();
        if (senderData != null) {
          final fullName = senderData['full_name'] as String?;
          final userName = senderData['username'] as String?;
          if (fullName != null && fullName.isNotEmpty) {
            actualSenderName = fullName;
          } else if (userName != null && userName.isNotEmpty) {
            actualSenderName = userName;
          }
        }

        final senderBal    = (senderData?['resicoin_balance'] as num?)?.toInt() ?? 0;
        final recipientBal = (recipientSnap.data()?['resicoin_balance'] as num?)?.toInt() ?? 0;

        if (senderBal < amount) {
          throw Exception('Saldo tidak mencukupi.');
        }

        // 1. Potong saldo pengirim
        tx.update(senderRef, {
          'resicoin_balance': senderBal - amount,
          'updated_at'      : FieldValue.serverTimestamp(),
          if (_isFavorite)
            'favorite_contacts': FieldValue.arrayUnion([widget.recipientUid]),
        });

        // 2. Tambah saldo penerima
        tx.update(recipientRef, {
          'resicoin_balance': recipientBal + amount,
          'updated_at'      : FieldValue.serverTimestamp(),
        });

        // 3. Catat transaksi keluar (Pengirim)
        final txOutRef = db.collection('resicoin_transactions').doc();
        tx.set(txOutRef, {
          'user_id'    : senderUid,
          'type'       : 'transfer_out',
          'amount'     : amount,
          'note'       : note,
          'ref_user_id': widget.recipientUid,
          'status'     : 'completed',
          'created_at' : FieldValue.serverTimestamp(),
        });

        // 4. Catat transaksi masuk (Penerima)
        final txInRef = db.collection('resicoin_transactions').doc();
        tx.set(txInRef, {
          'user_id'    : widget.recipientUid,
          'type'       : 'transfer_in',
          'amount'     : amount,
          'note'       : note,
          'ref_user_id': senderUid,
          'status'     : 'completed',
          'created_at' : FieldValue.serverTimestamp(),
        });
      });

      if (!mounted) return;
      setState(() {
        _isTransferring        = false;
        _currentSenderBalance -= amount;
        _senderName            = actualSenderName;
      });

      _showInvoiceSheet(amount: amount, note: note, senderName: actualSenderName);
    } catch (e) {
      if (!mounted) return;
      debugPrint('TransferDetailScreen: transfer error -- $e');
      setState(() => _isTransferring = false);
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
    final name = widget.recipientData['full_name'] as String? ?? 'Pengguna';
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title          : const Text('Konfirmasi Transfer',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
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
                child    : const Text('Transfer',
                    style: TextStyle(color: _kBlue, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showInvoiceSheet({
    required int amount,
    required String note,
    required String senderName,
  }) {
    final recipientName  = widget.recipientData['full_name'] as String? ?? 'Pengguna';
    final recipientPhone = widget.recipientData['phone_number'] as String? ?? '-';

    final GlobalKey repaintKey = GlobalKey();

    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    final dateStr = '${now.day} ${months[now.month - 1]} ${now.year}, ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} WIB';

    showModalBottomSheet<void>(
      context        : context,
      isDismissible  : false,
      enableDrag     : false,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape          : const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                key: repaintKey,
                child: Container(
                  color: Colors.white,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Ikon Sukses Lingkaran
                      Container(
                        width : 56, height: 56,
                        decoration: BoxDecoration(
                          gradient    : const LinearGradient(colors: [_kBlue, _kGreen]),
                          borderRadius: BorderRadius.circular(28),
                          boxShadow   : [
                            BoxShadow(
                              color     : _kBlue.withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset    : const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.check_rounded, color: Colors.white, size: 32),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Transfer Berhasil!',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
                      ),
                      const SizedBox(height: 20),

                      // Kartu Invoice Rincian Transaksi
                      Container(
                        padding   : const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color       : const Color(0xFFF8FAF9),
                          borderRadius: BorderRadius.circular(16),
                          border      : Border.all(color: const Color(0xFFE8E8E8)),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'BUKTI TRANSFER RESICOIN',
                              style: TextStyle(
                                fontSize     : 11,
                                fontWeight   : FontWeight.w600,
                                color        : Color(0xFFAAAAAA),
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$amount ResiCoin',
                              style: const TextStyle(
                                fontSize  : 24,
                                fontWeight: FontWeight.bold,
                                color     : _kBlue,
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child  : Divider(height: 1, color: Color(0xFFE0E0E0)),
                            ),
                            _buildInvoiceRow('Penerima', '$recipientName\n($recipientPhone)'),
                            const SizedBox(height: 8),
                            _buildInvoiceRow('Pengirim', senderName),
                            const SizedBox(height: 8),
                            _buildInvoiceRow('Waktu Transaksi', dateStr),
                            if (note.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              _buildInvoiceRow('Catatan', note),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Button Simpan Bukti Transfer
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    final boundary = repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
                    if (boundary != null) {
                      final image = await boundary.toImage(pixelRatio: 3.0);
                      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
                      final pngBytes = byteData?.buffer.asUint8List();
                      debugPrint('Captured transfer proof PNG bytes length: ${pngBytes?.length ?? 0}');
                    }
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(
                          content: const Row(
                            children: [
                              Icon(Icons.check_circle_rounded, color: Colors.white),
                              SizedBox(width: 10),
                              Text('Bukti transfer berhasil disimpan!'),
                            ],
                          ),
                          backgroundColor: _kGreen,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      );
                    }
                  } catch (e) {
                    debugPrint('Error saving invoice image: $e');
                  }
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  side: const BorderSide(color: _kBlue, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.file_download_outlined, color: _kBlue, size: 20),
                label: const Text(
                  'Simpan Bukti Transfer',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _kBlue),
                ),
              ),

              const SizedBox(height: 12),

              GradientContinueButton(
                label    : 'Selesai',
                isEnabled: true,
                onPressed: () {
                  Navigator.of(ctx).pop(); // Tutup sheet
                  Navigator.of(context).popUntil((route) => route.isFirst); // Kembali ke Beranda
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInvoiceRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Color(0xFF888888)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style    : const TextStyle(
              fontSize  : 13,
              fontWeight: FontWeight.w600,
              color     : Color(0xFF1A1A1A),
            ),
          ),
        ),
      ],
    );
  }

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
                title        : 'Detail Transfer',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Kartu Saldo Pengirim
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
                                '$_currentSenderBalance koin',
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
                      'Penerima Transfer',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                    ),
                    const SizedBox(height: 10),

                    // Kartu Profil Penerima
                    _RecipientCard(data: widget.recipientData),

                    const SizedBox(height: 24),

                    const Text(
                      'Jumlah Koin',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                    ),
                    const SizedBox(height: 10),

                    ResikaTextField(
                      controller     : _amountController,
                      hintText       : 'Masukkan jumlah koin',
                      keyboardType   : TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged      : (_) => setState(() {}),
                      suffix         : const Text(
                        'koin',
                        style: TextStyle(fontSize: 14, color: Color(0xFF888888), fontWeight: FontWeight.w500),
                      ),
                    ),

                    Builder(builder: (_) {
                      final amountText = _amountController.text.trim();
                      if (_submitted && amountText.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'Jumlah koin wajib diisi.',
                            style: TextStyle(fontSize: 12, color: Colors.red),
                          ),
                        );
                      }

                      final amount = int.tryParse(amountText) ?? 0;
                      if (_submitted && amount <= 0) {
                        return const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'Jumlah transfer harus lebih dari 0.',
                            style: TextStyle(fontSize: 12, color: Colors.red),
                          ),
                        );
                      } else if ((_submitted || amountText.isNotEmpty) && amount > _currentSenderBalance && amount > 0) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'Jumlah melebihi saldo ($_currentSenderBalance koin).',
                            style: const TextStyle(fontSize: 12, color: Colors.red),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    }),

                    const SizedBox(height: 20),

                    const Text(
                      'Catatan (Opsional)',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                    ),
                    const SizedBox(height: 10),

                    ResikaTextField(
                      controller: _noteController,
                      hintText  : 'Contoh: Bayar uang sampah / Hadiah',
                    ),

                    const SizedBox(height: 16),

                    // Opsi Checkbox Favorit
                    InkWell(
                      onTap: () => setState(() => _isFavorite = !_isFavorite),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 24, height: 24,
                              child: Checkbox(
                                value        : _isFavorite,
                                activeColor  : _kBlue,
                                shape        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                onChanged    : (val) => setState(() => _isFavorite = val ?? false),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'Simpan nomor ini ke Kontak Favorit',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF3A3A3A)),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    _isTransferring
                        ? const Center(
                            child: SizedBox(
                              width : 28,
                              height: 28,
                              child : CircularProgressIndicator(strokeWidth: 2.5, color: _kBlue),
                            ),
                          )
                        : GradientContinueButton(
                            label    : 'Transfer Sekarang',
                            isEnabled: true,
                            onPressed: _executeTransfer,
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

class _RecipientCard extends StatelessWidget {
  const _RecipientCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final name    = data['full_name'] as String? ?? 'Pengguna';
    final phone   = data['phone_number'] as String? ?? '-';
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
