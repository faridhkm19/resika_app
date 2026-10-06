import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_enums.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/recycling/domain/recycling_report_model.dart';
import '../features/recycling/providers/recycling_providers.dart';
import '../features/recycling/providers/recycling_notifiers.dart';
import '../features/resicoin/providers/resicoin_notifiers.dart';
import '../widgets/loading_widgets.dart';
import '../widgets/resika_page_header.dart';
import '../widgets/resika_text_field.dart';

const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);
const Color _kError = Color(0xFFE57373);

class OperatorRecyclingDetailScreen extends ConsumerStatefulWidget {
  const OperatorRecyclingDetailScreen({super.key, required this.reportId});

  final String reportId;

  @override
  ConsumerState<OperatorRecyclingDetailScreen> createState() =>
      _OperatorRecyclingDetailScreenState();
}

class _OperatorRecyclingDetailScreenState
    extends ConsumerState<OperatorRecyclingDetailScreen> {
  bool _isLoading = false;
  String _formatDate(DateTime? d) {
    if (d == null) return '-';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final time =
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return '${d.day} ${months[d.month - 1]} ${d.year}, $time';
  }


  Future<void> _approve() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final uid = ref.read(currentUserProvider).valueOrNull?.id;
      final report = ref.read(recyclingReportStreamProvider(widget.reportId)).valueOrNull;
      if (report == null) throw Exception('Laporan tidak ditemukan');
      
      final targetUserId = report.userId;
      final category = report.itemCategory;

      await ref.read(recyclingActionsProvider.notifier).verifyReport(
        widget.reportId,
        RecyclingVerificationStatus.approved,
        verifiedBy: uid,
      );
      // Proses reward ResiCoin via repository layer (arsitektur features/)
      await ref.read(resiCoinActionsProvider.notifier).earnRecyclingReward(
        reportId : widget.reportId,
        userId   : targetUserId,
        category : category.value,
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
          bottom: MediaQuery.of(ctx).viewInsets.bottom +
                  MediaQuery.of(ctx).padding.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
        final uid = ref.read(currentUserProvider).valueOrNull?.id;
        await ref.read(recyclingActionsProvider.notifier).verifyReport(
          widget.reportId,
          RecyclingVerificationStatus.rejected,
          rejectionReason: reasonController.text.trim(),
          verifiedBy: uid,
        );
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


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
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
            child: Consumer(
              builder: (context, ref, child) {
                final asyncDetail = ref.watch(recyclingReportStreamProvider(widget.reportId));

                if (asyncDetail.isLoading) {
                  return const SkeletonList(
                    count: 4,
                    cardType: SkeletonCardType.operator,
                  );
                }
                if (!asyncDetail.hasValue || asyncDetail.valueOrNull == null) {
                  return const Center(
                      child: Text('Data laporan tidak ditemukan.'));
                }

                final report = asyncDetail.valueOrNull!;
                final status = report.verificationStatus;

                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildPhoto(report),
                      const SizedBox(height: 16),
                      _buildStatusBadge(status),
                      const SizedBox(height: 20),
                      _buildSection('Informasi Pelapor', [
                        _buildInfoRow(
                            Icons.person_outline,
                            report.userName.isNotEmpty ? report.userName : '-'),
                      ]),
                      const SizedBox(height: 20),
                      _buildSection('Detail Laporan', [
                        _buildInfoRow(
                            Icons.recycling,
                            report.itemCategory.value),
                        _buildInfoRow(
                            Icons.access_time_outlined,
                            _formatDate(report.submittedAt)),
                        if (report.description.isNotEmpty)
                          _buildInfoRow(Icons.notes_outlined,
                              report.description),
                      ]),
                      
                      if (status == RecyclingVerificationStatus.rejected) ...[
                        const SizedBox(height: 20),
                        _buildSection('Alasan Penolakan', [
                          _buildInfoRow(Icons.feedback_outlined, 'Laporan ditolak oleh operator.'),
                        ]),
                      ],

                      if (status == RecyclingVerificationStatus.pending)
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


  Widget _buildPhoto(RecyclingReportModel report) {
    final photoUrl = report.photoUrl;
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
                  placeholder: (_, _) => const SkeletonBox(
                    width: double.infinity, height: double.infinity,
                    borderRadius: 0,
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

  Widget _buildStatusBadge(RecyclingVerificationStatus status) {
    Color color;
    String label;
    IconData icon;
    switch (status) {
      case RecyclingVerificationStatus.approved:
        color = _kGreen;
        label = 'Disetujui';
        icon  = Icons.check_circle_outline;
        break;
      case RecyclingVerificationStatus.rejected:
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
        mainAxisAlignment: MainAxisAlignment.center,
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
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: InlineSpinner(size: 28, strokeWidth: 2.5, color: _kBlue),
        ),
      );
    }
    return Row(
      children: [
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
