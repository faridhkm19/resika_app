import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';
import 'transfer_detail_screen.dart';

// Warna utama halaman
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Halaman pencarian penerima transfer ResiCoin (Halaman 1)
class TransferResiCoinScreen extends StatefulWidget {
  const TransferResiCoinScreen({super.key});

  @override
  State<TransferResiCoinScreen> createState() => _TransferResiCoinScreenState();
}

class _TransferResiCoinScreenState extends State<TransferResiCoinScreen> {
  final TextEditingController _phoneController = TextEditingController();

  // Data penerima koin
  Map<String, dynamic>? _recipientData;
  String?               _recipientUid;

  // Saldo pengirim koin
  int _senderBalance = 0;

  bool _isSearching = false;
  bool _searchDone  = false;
  String _searchError = '';

  @override
  void initState() {
    super.initState();
    _loadSenderBalance();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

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
      final digits = phone.replaceAll(RegExp(r'\D'), '');

      // Buat variasi format nomor HP yang mungkin tersimpan di Firestore
      final Set<String> variants = {phone, digits};
      if (digits.isNotEmpty) {
        if (digits.startsWith('62')) {
          final national = digits.substring(2);
          variants.add('+$digits');
          variants.add('0$national');
          variants.add(digits);
        } else if (digits.startsWith('0')) {
          final national = digits.substring(1);
          variants.add('+62$national');
          variants.add('62$national');
          variants.add(digits);
        } else {
          variants.add('+62$digits');
          variants.add('0$digits');
          variants.add('62$digits');
        }
      }

      final variantList = variants.where((s) => s.isNotEmpty).toList();

      QuerySnapshot<Map<String, dynamic>> snap = await FirebaseFirestore.instance
          .collection('users')
          .where('phone_number', whereIn: variantList)
          .limit(1)
          .get();

      // Fallback: Jika tidak cocok via whereIn, bandingkan digit murni dokumen users
      DocumentSnapshot<Map<String, dynamic>>? foundDoc;
      if (snap.docs.isNotEmpty) {
        foundDoc = snap.docs.first;
      } else if (digits.length >= 8) {
        final allUsersSnap = await FirebaseFirestore.instance
            .collection('users')
            .limit(50)
            .get();
        for (final doc in allUsersSnap.docs) {
          final dbPhone = doc.data()['phone_number'] as String? ?? '';
          final dbDigits = dbPhone.replaceAll(RegExp(r'\D'), '');
          if (dbDigits.isNotEmpty &&
              (dbDigits == digits ||
                  dbDigits.endsWith(digits) ||
                  digits.endsWith(dbDigits))) {
            foundDoc = doc;
            break;
          }
        }
      }

      if (!mounted) return;

      if (foundDoc == null) {
        setState(() {
          _isSearching = false;
          _searchDone  = true;
          _searchError = 'Pengguna dengan nomor HP ini tidak ditemukan.';
        });
        return;
      }

      if (foundDoc.id == myUid) {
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
        _recipientData = foundDoc!.data();
        _recipientUid  = foundDoc.id;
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

  void _goToDetailScreen() {
    if (_recipientUid == null || _recipientData == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TransferDetailScreen(
          recipientUid  : _recipientUid!,
          recipientData : _recipientData!,
          senderBalance : _senderBalance,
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
                    // Kartu Saldo Saya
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

                    const Text(
                      'Nomor HP Penerima',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                    ),
                    const SizedBox(height: 12),

                    // Form Pencarian Nomor HP
                    Row(
                      children: [
                        Expanded(
                          child: ResikaTextField(
                            controller     : _phoneController,
                            hintText       : 'Contoh: 08xxxxxxxxxx',
                            keyboardType   : TextInputType.phone,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            onChanged      : (_) {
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

                    if (_searchDone && _searchError.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          _searchError,
                          style: const TextStyle(fontSize: 13, color: Color(0xFFE57373)),
                        ),
                      ),

                    if (_recipientData != null) ...[
                      const SizedBox(height: 16),
                      _RecipientCard(data: _recipientData!),
                      const SizedBox(height: 32),
                      GradientContinueButton(
                        label    : 'Lanjutkan',
                        isEnabled: _recipientUid != null,
                        onPressed: _goToDetailScreen,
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

