import 'package:flutter/material.dart';
import '../widgets/loading_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/error/app_exception.dart';
import '../core/utils/app_enums.dart';
import '../features/pickup/domain/pickup_request_model.dart';
import '../features/pickup/providers/pickup_providers.dart';
import 'live_tracking_screen.dart';

String _normalizeVehicle(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final lower = raw.toLowerCase().replaceAll(' ', '_');
  if (lower == 'motor_roda_tiga' || lower == 'motor_tiga_roda') return 'motor_tiga_roda';
  if (lower == 'mobil_pick_up' || lower == 'mobil_pickup') return 'mobil_pickup';
  if (lower == 'truk_kontainer') return 'truk_kontainer';
  return lower;
}

const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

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

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen>
    with SingleTickerProviderStateMixin {
  // Pengontrol tab riwayat proses dan jadwal
  late final TabController _tabController;

  final List<String> _selectedVehicles = [];
  bool? _filterDone;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        setState(() {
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
            final double sheetBottom = MediaQuery.of(context).padding.bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, sheetBottom + 24),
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
          _buildHeader(),

          _buildTabBar(),

          _buildFilterChips(),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _PickupList(
                  tabStatuses: const [
                    PickupStatus.finished,
                    PickupStatus.delayed,
                    PickupStatus.cancelled,
                  ],
                  filterDone: _filterDone,
                  selectedVehicles: _selectedVehicles,
                  emptyLabel: 'Belum ada riwayat pickup.',
                ),
                // Tab 2: Proses (Process - In Process)
                _PickupList(
                  tabStatuses: const [
                    PickupStatus.inProcess,
                  ],
                  filterDone: null,
                  selectedVehicles: _selectedVehicles,
                  emptyLabel: 'Tidak ada pickup yang sedang diproses.',
                ),
                _PickupList(
                  tabStatuses: const [
                    PickupStatus.draft,
                    PickupStatus.scheduled,
                    PickupStatus.pendingAcceptance,
                  ],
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

class _PickupList extends ConsumerWidget {
  const _PickupList({
    required this.tabStatuses,
    required this.emptyLabel,
    this.filterDone,
    required this.selectedVehicles,
  });

  final List<PickupStatus> tabStatuses;
  final String emptyLabel;
  final bool?  filterDone; 
  final List<String> selectedVehicles;

  bool _isDone(PickupStatus status) => status == PickupStatus.finished;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Membaca semua pickup user melalui Riverpod
    final pickupsAsync = ref.watch(userPickupsProvider);

    return pickupsAsync.when(
      loading: () => const SingleChildScrollView(
        physics: NeverScrollableScrollPhysics(),
        child: SkeletonList(
          count: 5,
          cardType: SkeletonCardType.pickup,
          padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
        ),
      ),
      error: (e, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: Colors.grey.shade400, size: 40),
            const SizedBox(height: 10),
            Text(
              e is AppException ? e.message : 'Gagal memuat data. Coba lagi nanti.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
      data: (allPickups) {
        var filteredPickups = allPickups;

        if (tabStatuses.isNotEmpty) {
          filteredPickups = filteredPickups.where((req) {
            return tabStatuses.contains(req.status);
          }).toList();
        }

        // Urutkan berdasarkan created_at descending (terbaru di atas)
        filteredPickups.sort((a, b) {
          final tsA = a.createdAt;
          final tsB = b.createdAt;
          return tsB.compareTo(tsA);
        });
        
        if (filterDone != null) {
          filteredPickups = filteredPickups.where((req) {
            return _isDone(req.status) == filterDone;
          }).toList();
        }

        if (selectedVehicles.isNotEmpty) {
          final normalizedSelected = selectedVehicles.map(_normalizeVehicle).toSet();
          filteredPickups = filteredPickups.where((req) {
            final vType = req.vehicleType;
            return normalizedSelected.contains(_normalizeVehicle(vType));
          }).toList();
        }

        if (filteredPickups.isEmpty) {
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

        final double bottomPad = MediaQuery.of(context).padding.bottom + 100;
        return ListView.separated(
          padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
          itemCount: filteredPickups.length,
          separatorBuilder: (_, idx) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final request = filteredPickups[index];
            final status = request.status;

            final isTrackable = status == PickupStatus.inProcess || 
                                status == PickupStatus.scheduled || 
                                status == PickupStatus.pendingAcceptance || 
                                status == PickupStatus.cancelled;

            final card = _PickupCard(request: request);

            if (!isTrackable) return card;

            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => LiveTrackingScreen(
                        requestId:   request.id,
                        requestData: request.toMap(),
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
  const _PickupCard({required this.request});

  final PickupRequestModel request;

  @override
  Widget build(BuildContext context) {
    final String vehicleType    = request.vehicleType;
    final String pickupAddress  = request.pickupAddress;
    final PickupStatus status         = request.status;
    final int    priceEstimate  = request.priceEstimate.toInt();

    final DateTime ts = request.scheduledDate;
    final String scheduledDate = _formatDate(ts);

    IconData statusIcon;
    Color statusColor;
    String statusText;

    switch (status) {
      case PickupStatus.finished:
        statusIcon = Icons.check_circle;
        statusColor = _kBlue;
        statusText = 'Penjemputan Berhasil';
        break;
      case PickupStatus.inProcess:
        statusIcon = Icons.sync;
        statusColor = _kBlue;
        statusText = 'Sedang Diproses';
        break;
      case PickupStatus.delayed:
        statusIcon = Icons.error;
        statusColor = const Color(0xFFE57373);
        statusText = 'Tertunda';
        break;
      case PickupStatus.pendingAcceptance:
        statusIcon = Icons.hourglass_top_rounded;
        statusColor = _kBlue;
        statusText = 'Menunggu Konfirmasi';
        break;
      case PickupStatus.cancelled:
        statusIcon = Icons.do_not_disturb_on_rounded;
        statusColor = const Color(0xFFEF5350);
        statusText = 'Dibatalkan';
        break;
      case PickupStatus.scheduled:
      case PickupStatus.draft:
        statusIcon = Icons.schedule;
        statusColor = _kBlue;
        statusText = 'Dijadwalkan';
        break;
    }

    final bool isCancelled = status == PickupStatus.cancelled;
    final bool isDelayed   = status == PickupStatus.delayed;
    final bool hasVehicle  = vehicleType.isNotEmpty && (status == PickupStatus.inProcess || status == PickupStatus.finished);
    final bool cancelledHasVehicle = isCancelled && vehicleType.isNotEmpty;

    final IconData circleIcon;
    final Color circleColor;
    final bool circleIsSolid;
    if (isCancelled) {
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
            
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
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

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
                    'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des'];
    final timeStr = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    return '${date.day} ${months[date.month - 1]}, $timeStr';
  }

  String _formatPrice(int price) {
    return price.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]}.',
    );
  }
}
