import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Nanti akan ada
// import 'operator_profile_screen.dart'; // Tidak diperlukan di header karena Profil sekarang ada di tab navigasi

const Color _kBlue = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

class OperatorHomeScreen extends StatefulWidget {
  const OperatorHomeScreen({super.key});

  @override
  State<OperatorHomeScreen> createState() => _OperatorHomeScreenState();
}

class _OperatorHomeScreenState extends State<OperatorHomeScreen> {
  String? _uid;

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            _buildHeader(),
            const SizedBox(height: 24),
            
            // Grid Metrik
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildMetricsGrid(),
            ),
            const SizedBox(height: 32),

            // Jadwal Hari Ini
            _buildScheduleSection(),
            const SizedBox(height: 100), // padding bawah untuk NavBar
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
          child: StreamBuilder<DocumentSnapshot>(
            stream: _uid == null
                ? const Stream<DocumentSnapshot>.empty()
                : FirebaseFirestore.instance.collection('users').doc(_uid).snapshots(),
            builder: (context, snapshot) {
              String name = 'Operator';
              String? photoUrl;
              bool isFetching = snapshot.connectionState == ConnectionState.waiting;

              if (snapshot.hasData && snapshot.data!.exists) {
                final data = snapshot.data!.data() as Map<String, dynamic>?;
                if (data != null) {
                  if (data.containsKey('full_name')) {
                    name = data['full_name'];
                  }
                  if (data.containsKey('profile_photo_url')) {
                    photoUrl = data['profile_photo_url'];
                  }
                }
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Foto profil pengguna
                  if (isFetching)
                    const SizedBox(
                      width: 56,
                      height: 56,
                      child: CircleAvatar(
                        backgroundColor: Colors.white24,
                        child: SizedBox(
                          width: 26,
                          height: 26,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                      ),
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

                  // Teks sapaan pengguna
                  Expanded(
                    child: isFetching
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 60,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: Colors.white24,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Container(
                                width: 140,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: Colors.white24,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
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

                  // Ikon notifikasi
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: () {
                        // TODO: navigasi ke halaman notifikasi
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
        _buildMetricCard(
          title: 'Pengajuan Baru',
          stream: FirebaseFirestore.instance.collection('pickup_requests').where('status', isEqualTo: 'pending_acceptance').snapshots(),
          color: _kBlue,
          icon: Icons.inbox_outlined,
        ),
        _buildMetricCard(
          title: 'Sedang Berjalan',
          stream: FirebaseFirestore.instance.collection('pickup_requests').where('status', isEqualTo: 'in_process').snapshots(),
          color: _kBlue,
          icon: Icons.local_shipping_outlined,
        ),
        _buildMetricCard(
          title: 'Menunggu Verifikasi',
          stream: FirebaseFirestore.instance.collection('recycling_reports').where('verification_status', isEqualTo: 'pending').snapshots(),
          color: _kBlue,
          icon: Icons.pending_actions_rounded,
        ),
        _buildTodayFinishedMetricCard(),
      ],
    );
  }

  Widget _buildMetricCard({
    required String title,
    required Stream<QuerySnapshot> stream,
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
          // Watermark ikon di latar belakang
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
                // Ikon dalam kontainer melingkar
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                
                // Angka dan Judul
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StreamBuilder<QuerySnapshot>(
                      stream: stream,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const SizedBox(
                            height: 32,
                            width: 32,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          );
                        }
                        final count = snapshot.data?.docs.length ?? 0;
                        return Text(
                          count.toString(),
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A1A),
                            height: 1.1,
                          ),
                        );
                      },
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

  Widget _buildTodayFinishedMetricCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _kGreen.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Watermark ikon di latar belakang
          Positioned(
            right: -12,
            bottom: -12,
            child: Icon(
              Icons.task_alt_rounded,
              size: 80,
              color: _kGreen.withValues(alpha: 0.06),
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Ikon dalam kontainer melingkar
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _kGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.task_alt_rounded, color: _kGreen, size: 24),
                ),
                
                // Angka dan Judul
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('pickup_requests').where('status', isEqualTo: 'finished').snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const SizedBox(
                            height: 32,
                            width: 32,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          );
                        }
                        
                        int count = 0;
                        final now = DateTime.now();
                        final todayStart = DateTime(now.year, now.month, now.day);
                        final todayEnd = todayStart.add(const Duration(days: 1));

                        if (snapshot.hasData) {
                          for (var doc in snapshot.data!.docs) {
                            final data = doc.data() as Map<String, dynamic>;
                            if (data.containsKey('updated_at')) {
                              final updatedAt = (data['updated_at'] as Timestamp).toDate();
                              if (updatedAt.isAfter(todayStart) && updatedAt.isBefore(todayEnd)) {
                                count++;
                              }
                            }
                          }
                        }

                        return Text(
                          count.toString(),
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A1A),
                            height: 1.1,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Selesai Hari Ini',
                      style: TextStyle(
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
              // TODO: implement logic
              TextButton(
                onPressed: () {
                  // Navigate to PickupListScreen or change tab
                },
                child: const Text('Lihat Semua →'),
              ),
              */
            ],
          ),
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('pickup_requests').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(child: Text('Tidak ada jadwal hari ini.'));
            }

            final now = DateTime.now();
            final todayStart = DateTime(now.year, now.month, now.day);
            final todayEnd = todayStart.add(const Duration(days: 1));

            final todayDocs = snapshot.data!.docs.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              if (data.containsKey('scheduled_date')) {
                final date = (data['scheduled_date'] as Timestamp).toDate();
                return date.isAfter(todayStart) && date.isBefore(todayEnd);
              }
              return false;
            }).toList();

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
                final data = todayDocs[index].data() as Map<String, dynamic>;
                
                final userName = data['user_name'] ?? 'Warga';
                final address = data['pickup_address'] ?? '';
                String timeSlot = data['scheduled_time_slot'] ?? '';
                if (timeSlot.isEmpty || timeSlot == '-') {
                  final Timestamp? ts = data['scheduled_date'] as Timestamp?;
                  if (ts != null) {
                    final date = ts.toDate();
                    timeSlot = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
                  }
                }
                
                final status = data['status'] ?? 'pending_acceptance';

                Color statusColor = Colors.blue;
                String statusText = 'Menunggu';
                if (status == 'in_process') {
                  statusColor = Colors.orange;
                  statusText = 'Berjalan';
                } else if (status == 'finished') {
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
