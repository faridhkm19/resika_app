import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_enums.dart';
import '../features/recycling/domain/recycling_report_model.dart';
import '../features/recycling/providers/recycling_providers.dart';
import '../widgets/loading_widgets.dart';
import 'operator_recycling_detail_screen.dart';

const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);
const Color _kError = Color(0xFFE57373);

class OperatorRecyclingListScreen extends ConsumerStatefulWidget {
  const OperatorRecyclingListScreen({super.key});

  @override
  ConsumerState<OperatorRecyclingListScreen> createState() =>
      _OperatorRecyclingListScreenState();
}

class _OperatorRecyclingListScreenState
    extends ConsumerState<OperatorRecyclingListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _RecyclingTab(statusFilter: 'pending'),
                _RecyclingTab(statusFilter: 'history'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [_kBlue, _kGreen],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Center(
                child: Text(
                  'Verifikasi Daur Ulang',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              tabs: const [
                Tab(text: 'Menunggu'),
                Tab(text: 'Riwayat'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}


class _RecyclingTab extends ConsumerWidget {
  const _RecyclingTab({required this.statusFilter});

  final String statusFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncReports = statusFilter == 'pending'
        ? ref.watch(pendingRecyclingReportsProvider)
        : ref.watch(allRecyclingReportsProvider);

    if (asyncReports.isLoading) {
      final double bottomPad = MediaQuery.of(context).padding.bottom + 100;
      return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: SkeletonList(
          count: 6,
          cardType: SkeletonCardType.operator,
          padding: EdgeInsets.fromLTRB(24, 16, 24, bottomPad),
        ),
      );
    }

    if (asyncReports.hasError) {
      return Center(child: Text('Terjadi kesalahan: ${asyncReports.error}'));
    }

    final reports = asyncReports.valueOrNull ?? [];

    // Filter riwayat: semua yang bukan pending
    final displayReports = statusFilter == 'pending'
        ? reports
        : reports.where((r) => r.verificationStatus != RecyclingVerificationStatus.pending).toList();

    if (displayReports.isEmpty) {
      return _buildEmptyState();
    }

    final double bottomPad = MediaQuery.of(context).padding.bottom + 100;
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(24, 16, 24, bottomPad),
      itemCount: displayReports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final report = displayReports[index];
        return _RecyclingCard(report: report);
      },
    );
  }

  Widget _buildEmptyState() {
    final isHistory = statusFilter == 'history';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isHistory ? Icons.history : Icons.pending_actions_outlined,
              size: 56,
              color: Colors.black12,
            ),
            const SizedBox(height: 16),
            Text(
              isHistory
                  ? 'Belum ada riwayat verifikasi'
                  : 'Tidak ada laporan yang menunggu',
              style: const TextStyle(color: Colors.black45, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}


class _RecyclingCard extends StatelessWidget {
  const _RecyclingCard({required this.report});

  final RecyclingReportModel report;

  String _formatDate(DateTime? d) {
    if (d == null) return '-';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final userName   = report.userName.isNotEmpty ? report.userName : 'Warga';
    final category   = report.itemCategory.value;
    final photoUrl   = report.photoUrl;
    final status     = report.verificationStatus;
    final submittedAt = report.submittedAt;

    Color chipColor;
    String chipLabel;
    switch (status) {
      case RecyclingVerificationStatus.approved:
        chipColor = _kGreen;
        chipLabel = 'Disetujui';
        break;
      case RecyclingVerificationStatus.rejected:
        chipColor = _kError;
        chipLabel = 'Ditolak';
        break;
      default:
        chipColor = _kBlue;
        chipLabel = 'Menunggu';
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => OperatorRecyclingDetailScreen(reportId: report.id),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: photoUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: photoUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => const SkeletonBox(
                            width: 64,
                            height: 64,
                            borderRadius: 10,
                          ),
                          errorWidget: (_, _, _) => Container(
                            color: Colors.grey.shade100,
                            child: const Icon(
                              Icons.image_not_supported_outlined,
                              color: Colors.black26,
                            ),
                          ),
                        )
                      : Container(
                          color: Colors.grey.shade100,
                          child: const Icon(
                            Icons.image_not_supported_outlined,
                            color: Colors.black26,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            userName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1A1A),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: chipColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            chipLabel,
                            style: TextStyle(
                              color: chipColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    Row(
                      children: [
                        const Icon(Icons.recycling,
                            size: 14, color: Colors.black45),
                        const SizedBox(width: 4),
                        Text(
                          category,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    Row(
                      children: [
                        const Icon(Icons.access_time_outlined,
                            size: 14, color: Colors.black45),
                        const SizedBox(width: 4),
                        Text(
                          _formatDate(submittedAt),
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const Icon(Icons.chevron_right, color: Colors.black26, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
