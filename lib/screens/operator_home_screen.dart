import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_enums.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/pickup/providers/pickup_providers.dart';
import '../features/pickup/domain/pickup_request_model.dart';
import '../features/recycling/providers/recycling_providers.dart';
import '../widgets/loading_widgets.dart';

const Color _kBlue = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

class OperatorHomeScreen extends ConsumerStatefulWidget {
  const OperatorHomeScreen({super.key});

  @override
  ConsumerState<OperatorHomeScreen> createState() => _OperatorHomeScreenState();
}

class _OperatorHomeScreenState extends ConsumerState<OperatorHomeScreen> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final double bottomPadding = MediaQuery.of(context).padding.bottom + 100;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildMetricsGrid(),
            ),
            const SizedBox(height: 32),

            _buildScheduleSection(),
            SizedBox(height: bottomPadding), // padding bawah untuk NavBar
          ],
        ),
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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Consumer(
            builder: (context, ref, child) {
              final userAsync = ref.watch(currentUserProvider);
              final isFetching = userAsync.isLoading;
              final user = userAsync.valueOrNull;

              String name = user?.fullName ?? 'Operator';
              String? photoUrl = user?.profilePhotoUrl;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (isFetching)
                    const SkeletonBox(
                      width: 56, height: 56, borderRadius: 28,
                    )
                  else
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white24,
                      backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
                          ? NetworkImage(photoUrl)
                          : null,
                      child: (photoUrl == null || photoUrl.isEmpty)
                          ? const Icon(Icons.person, color: Colors.white, size: 32)
                          : null,
                    ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: isFetching
                        ? const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonLine(width: 60, height: 12),
                              SizedBox(height: 5),
                              SkeletonLine(width: 140, height: 18),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Selamat Datang',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 0.2,
                                  height: 1.1,
                                ),
                              ),
                              Text(
                                'Halo, $name',
                                style: const TextStyle(
                                  fontSize: 20,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.1,
                                  height: 1.1,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                  ),

                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: () {
                      },
                      icon: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(
                            Icons.notifications_outlined,
                            color: Colors.black87,
                            size: 24,
                          ),
                          Positioned(
                            right: 2,
                            top: 2,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE53935),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMetricsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.05,
      padding: EdgeInsets.zero,
      children: [
        Consumer(builder: (context, ref, child) {
          final count = ref.watch(pickupsByStatusProvider(PickupStatus.pendingAcceptance)).valueOrNull?.length ?? 0;
          return _buildMetricCardStatic(
            title: 'Pengajuan Baru',
            count: count,
            color: _kBlue,
            icon: Icons.inbox_outlined,
          );
        }),
        Consumer(builder: (context, ref, child) {
          final count = ref.watch(pickupsByStatusProvider(PickupStatus.inProcess)).valueOrNull?.length ?? 0;
          return _buildMetricCardStatic(
            title: 'Sedang Berjalan',
            count: count,
            color: _kBlue,
            icon: Icons.local_shipping_outlined,
          );
        }),
        Consumer(builder: (context, ref, child) {
          final count = ref.watch(pendingRecyclingReportsProvider).valueOrNull?.length ?? 0;
          return _buildMetricCardStatic(
            title: 'Menunggu Verifikasi',
            count: count,
            color: _kBlue,
            icon: Icons.pending_actions_rounded,
          );
        }),
        Consumer(builder: (context, ref, child) {
          final todayList = ref.watch(todayPickupsProvider).valueOrNull ?? [];
          final count = todayList.where((p) => p.status == PickupStatus.finished).length;
          return _buildMetricCardStatic(
            title: 'Selesai Hari Ini',
            count: count,
            color: _kGreen,
            icon: Icons.task_alt_rounded,
          );
        }),
      ],
    );
  }

  Widget _buildMetricCardStatic({
    required String title,
    required int count,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            bottom: -12,
            child: Icon(
              icon,
              size: 80,
              color: color.withValues(alpha: 0.06),
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      count.toString(),
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A),
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF888888),
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Jadwal Penjemputan Hari Ini',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              /* 
              TextButton(
                onPressed: () {
                },
                child: const Text('Lihat Semua →'),
              ),
              */
            ],
          ),
        ),
        const SizedBox(height: 12),
        Consumer(
          builder: (context, ref, child) {
            final todayAsync = ref.watch(todayPickupsProvider);
            if (todayAsync.isLoading) {
              return const SkeletonList(
                count: 4,
                cardType: SkeletonCardType.pickup,
                padding: EdgeInsets.symmetric(horizontal: 24),
              );
            }

            final rawDocs = todayAsync.valueOrNull ?? [];
            final todayDocs = List<PickupRequestModel>.from(rawDocs);
            // Urutkan jadwal agar yang terbaru (berdasarkan waktu pembuatan/jadwal) berada paling atas
            todayDocs.sort((a, b) => b.createdAt.compareTo(a.createdAt));

            if (todayDocs.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text('Tidak ada jadwal hari ini.', style: TextStyle(color: Colors.black54)),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: todayDocs.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final pickup = todayDocs[index];
                
                final userName = pickup.userName;
                final address = pickup.pickupAddress;
                
                // Construct a time slot from scheduledDate if not provided explicitly
                final date = pickup.scheduledDate;
                String timeSlot = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
                
                final status = pickup.status;

                Color statusColor = Colors.blue;
                String statusText = 'Menunggu';
                if (status == PickupStatus.inProcess) {
                  statusColor = Colors.orange;
                  statusText = 'Berjalan';
                } else if (status == PickupStatus.finished) {
                  statusColor = Colors.green;
                  statusText = 'Selesai';
                }

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              userName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              statusText,
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 16, color: Colors.black54),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              address,
                              style: const TextStyle(color: Colors.black54, fontSize: 13),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.access_time_outlined, size: 16, color: Colors.black54),
                          const SizedBox(width: 4),
                          Text(
                            timeSlot,
                            style: const TextStyle(color: Colors.black54, fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
