import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/recycling_reward_service.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';

const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);
const Color _kError = Color(0xFFE57373);

class OperatorRecyclingDetailScreen extends StatefulWidget {
  const OperatorRecyclingDetailScreen({super.key, required this.reportId});

  final String reportId;

  @override
  State<OperatorRecyclingDetailScreen> createState() =>
      _OperatorRecyclingDetailScreenState();
}

class _OperatorRecyclingDetailScreenState
    extends State<OperatorRecyclingDetailScreen> {
  bool _isLoading = false;
  String _formatDate(Timestamp? ts) {
    if (ts == null) return '-';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final d = ts.toDate();
    final time =
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return '${d.day} ${months[d.month - 1]} ${d.year}, $time';
  }

  // ── Aksi Setujui ────────────────────────────────────────────────────────────

  Future<void> _approve() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      // Baca data laporan untuk mendapatkan userId dan category
      final reportDoc = await FirebaseFirestore.instance
          .collection('recycling_reports')
          .doc(widget.reportId)
          .get();
      final reportData = reportDoc.data() ?? {};
      final targetUserId = (reportData['user_id'] as String?) ?? '';
      final category     = (reportData['item_category'] as String?) ?? '';

      await FirebaseFirestore.instance
          .collection('recycling_reports')
          .doc(widget.reportId)
          .update({
        'verification_status': 'approved',
        'verified_by'        : uid,
        'verified_at'        : FieldValue.serverTimestamp(),
      });
      // Proses reward ResiCoin (static method, guard idempotency ada di dalam service)
      await RecyclingRewardService.processApproval(
        reportId : widget.reportId,
        userId   : targetUserId,
        category : category,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan berhasil disetujui. Reward telah diberikan.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyetujui laporan: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Aksi Tolak (bottom sheet alasan) ────────────────────────────────────────

  Future<void> _showRejectDialog() async {
    final reasonController = TextEditingController();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Tolak Laporan Daur Ulang',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Berikan alasan penolakan (opsional)',
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 16),
            ResikaTextField(
              hintText: 'Contoh: Foto tidak jelas, barang tidak termasuk kategori',
              controller: reasonController,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      side: const BorderSide(color: Color(0xFFE8E8E8)),
                    ),
                    child: const Text(
                      'Batal',
                      style: TextStyle(color: Colors.black54, fontSize: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kError,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Tolak Laporan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isLoading = true);
      try {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        await FirebaseFirestore.instance
            .collection('recycling_reports')
            .doc(widget.reportId)
            .update({
          'verification_status': 'rejected',
          'rejection_reason'   : reasonController.text.trim(),
          'verified_by'        : uid,
          'verified_at'        : FieldValue.serverTimestamp(),
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Laporan berhasil ditolak.')),
          );
          Navigator.of(context).pop();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menolak laporan: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
    reasonController.dispose();
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Header identik dengan OperatorPickupDetailScreen
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: ResikaPageHeader(
                title: 'Detail Daur Ulang',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('recycling_reports')
                  .doc(widget.reportId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || !snapshot.data!.exists) {
                  return const Center(
                      child: Text('Data laporan tidak ditemukan.'));
                }

                final data =
                    snapshot.data!.data() as Map<String, dynamic>;
                final status =
                    (data['verification_status'] as String?) ?? 'pending';

                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildPhoto(data),
                      const SizedBox(height: 16),
                      _buildStatusBadge(status),
                      const SizedBox(height: 20),
                      _buildSection('Informasi Pelapor', [
                        _buildInfoRow(
                            Icons.person_outline,
                            (data['user_name'] as String?) ?? '-'),
                        if ((data['user_phone'] as String?)?.isNotEmpty ==
                            true)
                          _buildInfoRow(
                              Icons.phone_outlined, data['user_phone']),
                      ]),
                      const SizedBox(height: 20),
                      _buildSection('Detail Laporan', [
                        _buildInfoRow(
                            Icons.recycling,
                            (data['item_category'] as String?) ?? '-'),
                        _buildInfoRow(
                            Icons.access_time_outlined,
                            _formatDate(
                                data['submitted_at'] as Timestamp?)),
                        if ((data['description'] as String?)?.isNotEmpty ==
                            true)
                          _buildInfoRow(Icons.notes_outlined,
                              data['description'] as String),
                      ]),

                      // Area aksi — hanya tampil saat pending
                      if (status == 'pending')
                        Padding(
                          padding: const EdgeInsets.only(top: 28, bottom: 48),
                          child: _buildActionButtons(),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  Widget _buildPhoto(Map<String, dynamic> data) {
    final photoUrl = (data['photo_url'] as String?) ?? '';
    return GestureDetector(
      onTap: () => _openPhotoFullscreen(photoUrl),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 220,
          width: double.infinity,
          child: photoUrl.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: photoUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => Container(
                    color: Colors.grey.shade100,
                    child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                  errorWidget: (_, _, _) => Container(
                    color: Colors.grey.shade100,
                    child: const Icon(Icons.image_not_supported_outlined,
                        size: 48, color: Colors.black26),
                  ),
                )
              : Container(
                  color: Colors.grey.shade100,
                  child: const Icon(Icons.image_not_supported_outlined,
                      size: 48, color: Colors.black26),
                ),
        ),
      ),
    );
  }

  void _openPhotoFullscreen(String url) {
    if (url.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: InteractiveViewer(
            child: CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    String label;
    IconData icon;
    switch (status) {
      case 'approved':
        color = _kGreen;
        label = 'Disetujui';
        icon  = Icons.check_circle_outline;
        break;
      case 'rejected':
        color = _kError;
        label = 'Ditolak';
        icon  = Icons.cancel_outlined;
        break;
      default:
        color = _kBlue;
        label = 'Menunggu Verifikasi';
        icon  = Icons.pending_outlined;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 10),
        ...rows,
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.black45),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A1A)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: CircularProgressIndicator(),
        ),
      );
    }
    return Row(
      children: [
        // Tombol Tolak
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _showRejectDialog,
            icon: const Icon(Icons.close, size: 18, color: _kError),
            label: const Text(
              'Tolak',
              style: TextStyle(
                color: _kError,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              side: const BorderSide(color: _kError, width: 1.5),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Tombol Setujui
        Expanded(
          flex: 2,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_kBlue, _kGreen],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: _kGreen.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ElevatedButton.icon(
              onPressed: _approve,
              icon: const Icon(Icons.check, size: 18, color: Colors.white),
              label: const Text(
                'Setujui',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
