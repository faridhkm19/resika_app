import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'live_tracking_screen.dart';

// Normalisasi jenis kendaraan
String _normalizeVehicle(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final lower = raw.toLowerCase().replaceAll(' ', '_');
  if (lower == 'motor_roda_tiga' || lower == 'motor_tiga_roda') return 'motor_tiga_roda';
  if (lower == 'mobil_pick_up' || lower == 'mobil_pickup') return 'mobil_pickup';
  if (lower == 'truk_kontainer') return 'truk_kontainer';
  return lower;
}

// Warna dasar antarmuka
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Pemetaan ikon jenis kendaraan
IconData _vehicleIcon(String vehicleType) {
  final norm = _normalizeVehicle(vehicleType);
  switch (norm) {
    case 'mobil_pickup':
      return Icons.local_shipping;
    case 'truk_kontainer':
      return Icons.fire_truck;
    case 'motor_tiga_roda':
    default:
      return Icons.pedal_bike;
  }
}

// Halaman daftar aktivitas penjemputan
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen>
    with SingleTickerProviderStateMixin {
  // Pengontrol tab riwayat proses dan jadwal
  late final TabController _tabController;

  final List<String> _selectedVehicles = [];
  bool? _filterDone;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    // Pantau perubahan tab aktif
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        setState(() {
          // Reset filter saat pindah tab
          if (_tabController.index != 0) {
            _filterDone = null;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Ambil data pesanan pengguna dari database
  Query<Map<String, dynamic>> _buildQuery() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return FirebaseFirestore.instance
        .collection('pickup_requests')
        .where('user_id', isEqualTo: uid);
  }

  void _showStatusFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Status Transaksi',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildRadioOption(
                    'Selesai',
                    true,
                    _filterDone,
                    (val) {
                      setSheetState(() => _filterDone = val);
                      setState(() => _filterDone = val);
                      Navigator.pop(context);
                    },
                  ),
                  _buildRadioOption(
                    'Tidak Selesai',
                    false,
                    _filterDone,
                    (val) {
                      setSheetState(() => _filterDone = val);
                      setState(() => _filterDone = val);
                      Navigator.pop(context);
                    },
                  ),
                  _buildRadioOption(
                    'Semua Status',
                    null,
                    _filterDone,
                    (val) {
                      setSheetState(() => _filterDone = val);
                      setState(() => _filterDone = val);
                      Navigator.pop(context);
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRadioOption(String title, bool? value, bool? groupValue, ValueChanged<bool?> onChanged) {
    return InkWell(
      onTap: () => onChanged(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(
              value == groupValue
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: value == groupValue ? Colors.black : Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  void _toggleVehicleFilter(String vehicle) {
    setState(() {
      if (_selectedVehicles.contains(vehicle)) {
        _selectedVehicles.remove(vehicle);
      } else {
        _selectedVehicles.add(vehicle);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Header beranda
          _buildHeader(),

          // Tab bar aktivitas
          _buildTabBar(),

          // Filter opsi
          _buildFilterChips(),

          // Konten tab
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Riwayat (History - Finished, Success, Delayed, Cancelled)
                _PickupList(
                  query: _buildQuery(),
                  tabStatuses: const ['finished', 'success', 'delayed', 'cancelled'],
                  filterDone: _filterDone,
                  selectedVehicles: _selectedVehicles,
                  emptyLabel: 'Belum ada riwayat pickup.',
                ),
                // Tab 2: Proses (Process - In Process)
                // filterDone tidak relevan di tab ini, selalu null
                _PickupList(
                  query: _buildQuery(),
                  tabStatuses: const ['in_process'],
                  filterDone: null,
                  selectedVehicles: _selectedVehicles,
                  emptyLabel: 'Tidak ada pickup yang sedang diproses.',
                ),
                // Tab 3: Jadwal (Schedule - Draft, Scheduled, Pending Acceptance)
                // filterDone tidak relevan di tab ini, selalu null
                _PickupList(
                  query: _buildQuery(),
                  tabStatuses: const ['draft', 'scheduled', 'pending_acceptance'],
                  filterDone: null,
                  selectedVehicles: _selectedVehicles,
                  emptyLabel: 'Tidak ada pickup yang dijadwalkan.',
                ),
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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: const [
              Center(
                child: Text(
                  'Aktivitas',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        labelColor: _kBlue,
        unselectedLabelColor: Colors.grey.shade500,
        labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        unselectedLabelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        indicatorColor: _kBlue,
        indicatorWeight: 3.0,
        tabs: const [
          Tab(text: 'Riwayat'),
          Tab(text: 'Proses'),
          Tab(text: 'Jadwal'),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _FilterChip(
              label: 'Motor Roda Tiga',
              isSelected: _selectedVehicles.contains('Motor Roda Tiga'),
              onTap: () => _toggleVehicleFilter('Motor Roda Tiga'),
            ),
            const SizedBox(width: 8),
            _FilterChip(
              label: 'Mobil Pick Up',
              isSelected: _selectedVehicles.contains('Mobil Pick Up'),
              onTap: () => _toggleVehicleFilter('Mobil Pick Up'),
            ),
            const SizedBox(width: 8),
            _FilterChip(
              label: 'Truk Kontainer',
              isSelected: _selectedVehicles.contains('Truk Kontainer'),
              onTap: () => _toggleVehicleFilter('Truk Kontainer'),
            ),
            // Opsi filter pada tab riwayat
            if (_tabController.index == 0) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _showStatusFilterSheet,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: _filterDone != null ? _kBlue : const Color(0xFFE8E8E8),
                  ),
                  child: Row(
                    children: [
                      Text(
                        _filterDone == true
                            ? 'Selesai'
                            : (_filterDone == false ? 'Tidak Selesai' : 'Status'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _filterDone != null ? Colors.white : Colors.black87,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _filterDone != null ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right,
                        size: 16,
                        color: _filterDone != null ? Colors.white : Colors.black87,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String   label;
  final bool     isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: isSelected ? _kBlue : const Color(0xFFE8E8E8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }
}

class _PickupList extends StatelessWidget {
  const _PickupList({
    required this.query,
    required this.tabStatuses,
    required this.emptyLabel,
    this.filterDone,
    required this.selectedVehicles,
  });

  final Query<Map<String, dynamic>> query;
  final List<String> tabStatuses;
  final String emptyLabel;
  final bool?  filterDone; 
  final List<String> selectedVehicles;

  // Status penjemputan selesai
  bool _isDone(String status) => status == 'finished' || status == 'success';

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: _kBlue,
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, color: Colors.grey.shade400, size: 40),
                const SizedBox(height: 10),
                Text(
                  'Gagal memuat data. Coba lagi nanti.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                ),
              ],
            ),
          );
        }

        var docs = snapshot.data?.docs ?? [];
        
        // Filter pesanan per kategori tab
        if (tabStatuses.isNotEmpty) {
          docs = docs.where((doc) {
            final status = (doc.data()['status'] as String?) ?? '';
            return tabStatuses.contains(status);
          }).toList();
        }

        // Urutkan pesanan dari yang terbaru
        docs.sort((a, b) {
          final tsA = a.data()['created_at'] as Timestamp?;
          final tsB = b.data()['created_at'] as Timestamp?;
          if (tsA == null && tsB == null) return 0;
          if (tsA == null) return 1;
          if (tsB == null) return -1;
          return tsB.compareTo(tsA);
        });
        
        // Filter status penyelesaian pesanan
        if (filterDone != null) {
          docs = docs.where((doc) {
            final status = (doc.data()['status'] as String?) ?? '';
            return _isDone(status) == filterDone;
          }).toList();
        }

        // Filter jenis armada kendaraan
        if (selectedVehicles.isNotEmpty) {
          final normalizedSelected = selectedVehicles.map(_normalizeVehicle).toSet();
          docs = docs.where((doc) {
            final vType = doc.data()['vehicle_type'] as String?;
            return normalizedSelected.contains(_normalizeVehicle(vType));
          }).toList();
        }

        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.inbox_outlined,
                  color: Colors.grey.shade300,
                  size: 56,
                ),
                const SizedBox(height: 14),
                Text(
                  emptyLabel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade400,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          itemCount: docs.length,
          separatorBuilder: (_, idx) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final doc    = docs[index];
            final data   = doc.data();
            final status = (data['status'] as String?) ?? '';

            // Tampilkan layar pelacakan pesanan
            final isTrackable = status == 'in_process' || status == 'scheduled' || status == 'pending_acceptance' || status == 'cancelled';

            final card = _PickupCard(data: data);

            if (!isTrackable) return card;

            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => LiveTrackingScreen(
                        requestId:   doc.id,
                        requestData: data,
                      ),
                    ),
                  );
                },
                child: card,
              ),
            );
          },
        );
      },
    );
  }
}

class _PickupCard extends StatelessWidget {
  const _PickupCard({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final String? vehicleType    = data['vehicle_type'] as String?;
    final String pickupAddress  = (data['pickup_address'] as String?) ?? '-';
    final String status         = (data['status']         as String?) ?? 'scheduled';
    final int    priceEstimate  = ((data['price_estimate'] as num?)    ?? 0).toInt();

    final Timestamp? ts = data['scheduled_date'] as Timestamp?;
    final String scheduledDate = ts != null
        ? _formatDate(ts.toDate())
        : '-';

    // Label dan warna status pesanan
    IconData statusIcon;
    Color statusColor;
    String statusText;

    switch (status) {
      case 'finished':
      case 'success':
        statusIcon = Icons.check_circle;
        statusColor = _kBlue;
        statusText = 'Penjemputan Berhasil';
        break;
      case 'in_process':
        statusIcon = Icons.sync;
        statusColor = _kBlue;
        statusText = 'Sedang Diproses';
        break;
      case 'delayed':
        statusIcon = Icons.error;
        statusColor = const Color(0xFFE57373);
        statusText = 'Tertunda';
        break;
      case 'pending_acceptance':
        statusIcon = Icons.hourglass_top_rounded;
        statusColor = _kBlue;
        statusText = 'Menunggu Konfirmasi';
        break;
      case 'cancelled':
        statusIcon = Icons.do_not_disturb_on_rounded;
        statusColor = const Color(0xFFEF5350);
        statusText = 'Dibatalkan';
        break;
      case 'scheduled':
      case 'draft':
      default:
        statusIcon = Icons.schedule;
        statusColor = _kBlue;
        statusText = 'Dijadwalkan';
        break;
    }

    // Ikon status armada kendaraan
    final bool isCancelled = status == 'cancelled';
    final bool isDelayed   = status == 'delayed';
    final bool hasVehicle  = vehicleType != null && vehicleType.isNotEmpty && (status == 'in_process' || status == 'finished' || status == 'success');
    // Untuk cancelled, kita tetap bisa baca vehicleType-nya (bila ada driver yang sudah ditetapkan)
    final bool cancelledHasVehicle = isCancelled && vehicleType != null && vehicleType.isNotEmpty;

    final IconData circleIcon;
    final Color circleColor;
    final bool circleIsSolid;
    if (isCancelled) {
      // Tampilkan icon kendaraan (atau hourglass jika belum ada) dengan warna abu-abu disabled
      circleIcon = cancelledHasVehicle
          ? _vehicleIcon(vehicleType)
          : Icons.hourglass_top_rounded;
      circleColor = const Color(0xFFBDBDBD);
      circleIsSolid = false;
    } else if (isDelayed) {
      circleIcon = Icons.warning_rounded;
      circleColor = const Color(0xFFFFA726);
      circleIsSolid = true;
    } else if (hasVehicle) {
      circleIcon = _vehicleIcon(vehicleType);
      circleColor = _kBlue;
      circleIsSolid = false;
    } else {
      circleIcon = Icons.hourglass_top_rounded;
      circleColor = _kBlue;
      circleIsSolid = false;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8E8E8)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Informasi tanggal dan estimasi biaya
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  scheduledDate,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFAAAAAA),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'Rp${_formatPrice(priceEstimate)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Informasi armada dan lokasi penjemputan
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Ikon status kendaraan
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: circleIsSolid
                        ? circleColor
                        : isCancelled
                            ? const Color(0xFFF5F5F5)
                            : Colors.transparent,
                    border: circleIsSolid
                        ? null
                        : Border.all(
                            color: isCancelled
                                ? const Color(0xFFE0E0E0)
                                : const Color(0xFFE8EEF2),
                            width: 1.5,
                          ),
                  ),
                  child: Center(
                    child: Icon(
                      circleIcon,
                      color: circleIsSolid ? Colors.white : circleColor,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                
                // Informasi alamat dan status
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pickupAddress,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A1A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              statusIcon,
                              color: statusColor,
                              size: 13,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              statusText,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Format tanggal dan jam
  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
                    'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des'];
    final timeStr = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    return '${date.day} ${months[date.month - 1]}, $timeStr';
  }

  // Format nominal rupiah
  String _formatPrice(int price) {
    return price.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]}.',
    );
  }
}
