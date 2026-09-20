import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'operator_recycling_detail_screen.dart';

const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);
const Color _kError = Color(0xFFE57373);

class OperatorRecyclingListScreen extends StatefulWidget {
  const OperatorRecyclingListScreen({super.key});

  @override
  State<OperatorRecyclingListScreen> createState() =>
      _OperatorRecyclingListScreenState();
}

class _OperatorRecyclingListScreenState
    extends State<OperatorRecyclingListScreen>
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

// ─── Tab konten ───────────────────────────────────────────────────────────────

class _RecyclingTab extends StatelessWidget {
  const _RecyclingTab({required this.statusFilter});

  /// 'pending' untuk tab Menunggu; 'history' untuk tab Riwayat
  final String statusFilter;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('recycling_reports')
          .orderBy('submitted_at', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState();
        }

        // Filter lokal berdasarkan verification_status
        final allDocs = snapshot.data!.docs;
        final filtered = allDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final status = (data['verification_status'] as String?) ?? 'pending';
          if (statusFilter == 'pending') return status == 'pending';
          return status == 'approved' || status == 'rejected';
        }).toList();

        if (filtered.isEmpty) return _buildEmptyState();

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 100),
          itemCount: filtered.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final doc  = filtered[index];
            final data = doc.data() as Map<String, dynamic>;
            return _RecyclingCard(reportId: doc.id, data: data);
          },
        );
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

// ─── Kartu item laporan ────────────────────────────────────────────────────────

class _RecyclingCard extends StatelessWidget {
  const _RecyclingCard({required this.reportId, required this.data});

  final String reportId;
  final Map<String, dynamic> data;

  String _formatDate(Timestamp? ts) {
    if (ts == null) return '-';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final d = ts.toDate();
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final userName   = (data['user_name']            as String?) ?? 'Warga';
    final category   = (data['item_category']         as String?) ?? '-';
    final photoUrl   = (data['photo_url']             as String?) ?? '';
    final status     = (data['verification_status']   as String?) ?? 'pending';
    final submittedAt = data['submitted_at'] as Timestamp?;

    Color chipColor;
    String chipLabel;
    switch (status) {
      case 'approved':
        chipColor = _kGreen;
        chipLabel = 'Disetujui';
        break;
      case 'rejected':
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
            builder: (_) => OperatorRecyclingDetailScreen(reportId: reportId),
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
              // Thumbnail foto
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: photoUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: photoUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => Container(
                            color: Colors.grey.shade100,
                            child: const Icon(
                              Icons.image_outlined,
                              color: Colors.black26,
                            ),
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

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nama + chip status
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

                    // Kategori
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

                    // Waktu submit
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
