import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_enums.dart';
import '../features/pickup/domain/pickup_request_model.dart';
import '../features/pickup/providers/pickup_providers.dart';
import '../widgets/loading_widgets.dart';
import 'operator_pickup_detail_screen.dart';

const Color _kBlue = Color(0xFF5DA1D2);

class OperatorPickupListScreen extends ConsumerStatefulWidget {
  const OperatorPickupListScreen({super.key});

  @override
  ConsumerState<OperatorPickupListScreen> createState() => _OperatorPickupListScreenState();
}

class _OperatorPickupListScreenState extends ConsumerState<OperatorPickupListScreen> {
  String _selectedFilter = 'Semua';

  final List<String> _filters = ['Semua', 'Menunggu', 'Berjalan', 'Selesai'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildHeader(),
          _buildFilterChips(),
          Expanded(
            child: _buildPickupList(),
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
          colors: [_kBlue, Color(0xFF66B054)], // matching _kGreen from wave 1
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
                  'Daftar Penjemputan',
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

  Widget _buildFilterChips() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _filters.map((filter) {
            final isSelected = _selectedFilter == filter;
            return Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedFilter = filter;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: isSelected ? _kBlue : const Color(0xFFE8E8E8),
                  ),
                  child: Text(
                    filter,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildPickupList() {
    return Consumer(builder: (context, ref, child) {
      final AsyncValue<List<PickupRequestModel>> asyncPickups;

      if (_selectedFilter == 'Semua') {
        asyncPickups = ref.watch(allPickupsProvider);
      } else if (_selectedFilter == 'Menunggu') {
        asyncPickups = ref.watch(pickupsByStatusProvider(PickupStatus.pendingAcceptance));
      } else if (_selectedFilter == 'Berjalan') {
        asyncPickups = ref.watch(pickupsByStatusProvider(PickupStatus.inProcess));
      } else if (_selectedFilter == 'Selesai') {
        // Hanya finished (tidak ada status 'success' di PickupStatus)
        asyncPickups = ref.watch(pickupsByStatusProvider(PickupStatus.finished));
      } else {
        asyncPickups = const AsyncData([]);
      }

      if (asyncPickups.isLoading) {
        final double bottomPad = MediaQuery.of(context).padding.bottom + 100;
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: SkeletonList(
            count: 6,
            cardType: SkeletonCardType.operator,
            padding: EdgeInsets.fromLTRB(24, 0, 24, bottomPad),
          ),
        );
      }

      if (asyncPickups.hasError) {
        return Center(child: Text('Terjadi kesalahan: ${asyncPickups.error}'));
      }

      final docs = asyncPickups.valueOrNull ?? [];

      if (docs.isEmpty) {
        return const Center(
          child: Text(
            'Tidak ada data penjemputan.',
            style: TextStyle(color: Colors.black54),
          ),
        );
      }

      final double bottomPad = MediaQuery.of(context).padding.bottom + 100;
      return ListView.separated(
        padding: EdgeInsets.fromLTRB(24, 0, 24, bottomPad),
        itemCount: docs.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final pickup = docs[index];

          final userName = pickup.userName.isNotEmpty ? pickup.userName : 'Warga';
          final userPhone = pickup.userPhone.isNotEmpty ? pickup.userPhone : '-';
          final address = pickup.pickupAddress.isNotEmpty ? pickup.pickupAddress : '-';
          
          final date = pickup.scheduledDate;
          String timeSlot = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

          final vehicleType = pickup.vehicleType.isNotEmpty ? pickup.vehicleType : '-';
          final status = pickup.status;

          Color statusColor = Colors.blue;
          String statusText = 'Menunggu';
          if (status == PickupStatus.inProcess) {
            statusColor = Colors.orange;
            statusText = 'Berjalan';
          } else if (status == PickupStatus.finished) {
            statusColor = Colors.green;
            statusText = 'Selesai';
          } else if (status == PickupStatus.cancelled || status == PickupStatus.delayed) {
            statusColor = Colors.red;
            statusText = status == PickupStatus.cancelled ? 'Dibatalkan' : 'Tertunda';
          }

          return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => OperatorPickupDetailScreen(requestId: pickup.id),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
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
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1A1A1A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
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
                          const Icon(Icons.phone_outlined, size: 16, color: Colors.black54),
                          const SizedBox(width: 6),
                          Text(
                            userPhone,
                            style: const TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.location_on_outlined, size: 16, color: Colors.black54),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              address,
                              style: const TextStyle(fontSize: 13, color: Colors.black54),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: Color(0xFFE8E8E8)),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          const Icon(Icons.access_time_outlined, size: 16, color: Colors.black54),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              timeSlot,
                              style: const TextStyle(fontSize: 13, color: Colors.black54, fontWeight: FontWeight.w500),
                            ),
                          ),
                          Icon(_getVehicleIcon(vehicleType), size: 16, color: Colors.black54),
                          const SizedBox(width: 6),
                          Text(
                            _normalizeVehicleDisplay(vehicleType),
                            style: const TextStyle(fontSize: 13, color: Colors.black54, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _normalizeVehicleDisplay(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    final lower = raw.toLowerCase().replaceAll(' ', '_');
    if (lower == 'motor_roda_tiga' || lower == 'motor_tiga_roda') return 'Motor Roda Tiga';
    if (lower == 'mobil_pick_up' || lower == 'mobil_pickup') return 'Mobil Pick Up';
    if (lower == 'truk_kontainer') return 'Truk Kontainer';
    return raw;
  }

  IconData _getVehicleIcon(String? raw) {
    if (raw == null || raw.isEmpty) return Icons.directions_car_outlined;
    final lower = raw.toLowerCase().replaceAll(' ', '_');
    if (lower == 'motor_roda_tiga' || lower == 'motor_tiga_roda') return Icons.moped_outlined;
    if (lower == 'mobil_pick_up' || lower == 'mobil_pickup') return Icons.local_shipping_outlined;
    if (lower == 'truk_kontainer' || lower.contains('truk')) return Icons.fire_truck_outlined;
    return Icons.directions_car_outlined;
  }
}
