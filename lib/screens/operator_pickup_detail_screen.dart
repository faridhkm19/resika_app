import 'package:resika_app/core/utils/snackbar_utils.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/utils/app_enums.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/pickup/domain/pickup_request_model.dart';
import '../features/pickup/providers/pickup_providers.dart';
import '../features/pickup/providers/pickup_notifiers.dart';
import '../features/pickup/domain/waste_item_model.dart';
import '../features/pickup/services/tracking_simulator.dart';
import '../features/resicoin/providers/resicoin_notifiers.dart';
import '../widgets/loading_widgets.dart';
import '../widgets/resika_page_header.dart';

const Color _kBlue = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

class OperatorPickupDetailScreen extends ConsumerStatefulWidget {
  const OperatorPickupDetailScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<OperatorPickupDetailScreen> createState() => _OperatorPickupDetailScreenState();
}

class _OperatorPickupDetailScreenState extends ConsumerState<OperatorPickupDetailScreen> {
  bool _isLoading = false;
  int _currentPhotoPage = 0;
  String _selectedVehicle = ''; // dipilih operator saat pending

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }


  Future<void> _acceptRequest() async {
    if (_isLoading) return;
    if (_selectedVehicle.isEmpty) {
      SnackbarUtils.showCustomSnackBar(context, 'Pilih jenis kendaraan terlebih dahulu', isError: false);
      return;
    }
    setState(() => _isLoading = true);
    try {
      final uid = ref.read(currentUserProvider).valueOrNull?.id;
      await ref.read(pickupActionsProvider.notifier).updatePickupStatus(
        widget.requestId,
        PickupStatus.inProcess,
        operatorId: uid,
        vehicleType: _selectedVehicle,
      );
      
      // Invalidate provider so that the detail screen re-fetches the latest data and updates the UI
      ref.invalidate(pickupDetailProvider(widget.requestId));

      TrackingSimulator.instance.startForRequest(widget.requestId);
      if (mounted) {
        SnackbarUtils.showCustomSnackBar(context, 'Request diterima. Penjemputan sedang berjalan.', isError: false);
      }
    } catch (e) {
      if (mounted) {
        SnackbarUtils.showCustomSnackBar(context, 'Gagal menerima request. Coba lagi.', isError: true);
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
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 24, right: 24, top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom +
                    MediaQuery.of(ctx).padding.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tolak Request Penjemputan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
              ),
              const SizedBox(height: 4),
              const Text(
                'Berikan alasan penolakan (opsional)',
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Contoh: Armada tidak tersedia pada tanggal tersebut',
                  hintStyle: const TextStyle(fontSize: 13, color: Colors.black38),
                  filled: true,
                  fillColor: const Color(0xFFF9F9F9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE8E8E8)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE8E8E8)),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        side: const BorderSide(color: Color(0xFFE8E8E8)),
                      ),
                      child: const Text('Batal', style: TextStyle(color: Colors.black54, fontSize: 14)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE57373),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Tolak Request',
                        style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    if (confirmed == true && mounted) {
      setState(() => _isLoading = true);
      try {
        await ref.read(pickupActionsProvider.notifier).cancelPickup(
          widget.requestId,
          reason: reasonController.text.trim(),
        );
        if (mounted) {
          SnackbarUtils.showCustomSnackBar(context, 'Request berhasil ditolak.', isError: false);
          Navigator.of(context).pop();
        }
      } catch (e) {
        if (mounted) {
          SnackbarUtils.showCustomSnackBar(context, 'Gagal menolak request. Coba lagi.', isError: true);
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
    reasonController.dispose();
  }

  Future<void> _markFinished() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final pickup = ref.read(pickupDetailProvider(widget.requestId)).valueOrNull;
      
      await ref.read(pickupActionsProvider.notifier).markFinished(widget.requestId);
      
      // Invalidate provider agar halaman memuat ulang status terbaru (Selesai)
      ref.invalidate(pickupDetailProvider(widget.requestId));

      int coinsAwarded = 0;
      if (pickup != null && pickup.userId.isNotEmpty) {
        coinsAwarded = await ref.read(resiCoinActionsProvider.notifier).earnPickupReward(
          requestId: widget.requestId,
          userId: pickup.userId,
        );
      }

      if (mounted) {
        String msg = 'Penjemputan berhasil ditandai selesai.';
        if (coinsAwarded > 0) {
          msg += ' +$coinsAwarded ResiCoins diberikan ke warga.';
        }
        SnackbarUtils.showCustomSnackBar(context, msg, isError: false);
      }
    } catch (e) {
      if (mounted) {
        SnackbarUtils.showCustomSnackBar(context, 'Gagal memperbarui status. Coba lagi.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _callResident(String phone) async {
    if (phone.isEmpty || phone == '-') return;
    
    final Uri telUri = Uri(scheme: 'tel', path: phone);
    try {
      if (await canLaunchUrl(telUri)) {
        await launchUrl(telUri);
      } else {
        if (mounted) {
          SnackbarUtils.showCustomSnackBar(context, 'Tidak dapat membuka aplikasi telepon', isError: false);
        }
      }
    } catch (e) {
      if (mounted) {
        SnackbarUtils.showCustomSnackBar(context, 'Terjadi kesalahan saat memanggil', isError: false);
      }
    }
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
                title: 'Detail Penjemputan',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),

          Expanded(
            child: Consumer(
              builder: (context, ref, child) {
                final asyncDetail = ref.watch(pickupDetailProvider(widget.requestId));

                if (asyncDetail.isLoading) {
                  return const SkeletonList(
                    count: 5,
                    cardType: SkeletonCardType.pickup,
                  );
                }

                final pickup = asyncDetail.valueOrNull;

                if (pickup == null) {
                  return const Center(child: Text('Data tidak ditemukan.'));
                }

                final status = pickup.status;
                final List<String> rawPhotos = pickup.wastePhotoUrls;
                
                final savedVehicle = pickup.vehicleType;
                if (_selectedVehicle.isEmpty && savedVehicle.isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _selectedVehicle = savedVehicle);
                  });
                }
                
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (rawPhotos.isNotEmpty) _buildPhotoCarousel(rawPhotos),

                      _buildStatusHeader(status),
                      const SizedBox(height: 20),

                      _buildResidentInfo(pickup),
                      const SizedBox(height: 24),
                      
                      _buildScheduleAndLocationInfo(pickup),
                      const SizedBox(height: 24),
                      
                      _buildWasteInfo(pickup),
                      const SizedBox(height: 24),
                      
                      _buildNotesInfo(pickup),

                      _buildActionArea(status),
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

  Widget _buildStatusHeader(PickupStatus status) {
    Color statusColor = Colors.blue;
    String statusText = 'Menunggu Konfirmasi';
    
    if (status == PickupStatus.inProcess) {
      statusColor = Colors.orange;
      statusText = 'Sedang Berjalan';
    } else if (status == PickupStatus.finished) {
      statusColor = Colors.green;
      statusText = 'Penjemputan Selesai';
    } else if (status == PickupStatus.cancelled || status == PickupStatus.delayed) {
      statusColor = Colors.red;
      statusText = status == PickupStatus.cancelled ? 'Dibatalkan' : 'Tertunda';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          statusText,
          style: TextStyle(
            color: statusColor,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  Widget _buildResidentInfo(PickupRequestModel pickup) {
    final userName = pickup.userName.isNotEmpty ? pickup.userName : 'Warga';
    final userPhone = pickup.userPhone.isNotEmpty ? pickup.userPhone : '-';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Informasi Warga',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const CircleAvatar(
              backgroundColor: Color(0xFFE8E8E8),
              child: Icon(Icons.person, color: Colors.black54),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    userPhone,
                    style: const TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => _callResident(userPhone),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _kBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.phone, size: 16, color: _kBlue),
                    SizedBox(width: 6),
                    Text(
                      'Hubungi',
                      style: TextStyle(color: _kBlue, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildScheduleAndLocationInfo(PickupRequestModel pickup) {
    final address = pickup.pickupAddress.isNotEmpty ? pickup.pickupAddress : '-';
    final vehicleType = pickup.vehicleType.isNotEmpty ? pickup.vehicleType : '-';
    
    final DateTime scheduledDateTime = pickup.scheduledDate;
    final String scheduledDate = _formatDate(scheduledDateTime);
    final String scheduledTime = _formatTime(scheduledDateTime);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Jadwal & Lokasi',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 12),
        _buildInfoRow(Icons.calendar_today_outlined, scheduledDate),
        const SizedBox(height: 8),
        _buildInfoRow(Icons.access_time_outlined, scheduledTime),
        const SizedBox(height: 8),
        _buildInfoRow(Icons.location_on_outlined, address),
        const SizedBox(height: 8),
        _buildInfoRow(_getVehicleIcon(vehicleType), _normalizeVehicleDisplay(vehicleType)),
      ],
    );
  }

  Widget _buildPhotoCarousel(List<dynamic> rawPhotos) {
    final pageController = PageController();

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 200,
            child: PageView.builder(
              controller: pageController,
              itemCount: rawPhotos.length,
              onPageChanged: (index) {
                setState(() => _currentPhotoPage = index);
              },
              itemBuilder: (context, index) {
                final url = rawPhotos[index].toString();
                return GestureDetector(
                  onTap: () => _showFullPhoto(url),
                  child: CachedNetworkImage(
                    imageUrl: url,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => const SkeletonBox(
                      width: double.infinity, height: double.infinity,
                      borderRadius: 0,
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: Colors.grey.shade100,
                      child: const Icon(
                        Icons.broken_image_outlined,
                        color: Colors.grey,
                        size: 40,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        if (rawPhotos.length > 1) ...[  
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(rawPhotos.length, (index) {
              final isActive = index == _currentPhotoPage;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  width: isActive ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isActive ? _kBlue : const Color(0xFFCCCCCC),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
        ],

        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.photo_library_outlined, size: 14, color: _kGreen),
                const SizedBox(width: 4),
                Text(
                  'Foto Sampah',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            Text(
              rawPhotos.length > 1
                  ? 'Geser untuk melihat semua (${rawPhotos.length} foto)'
                  : '${rawPhotos.length} foto · Tap untuk perbesar',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  void _showFullPhoto(String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.contain,
            placeholder: (context, url) => const ColoredBox(
              color: Colors.black,
              child: Center(
                child: InlineSpinner(
                  size: 28, strokeWidth: 2.5, color: Colors.white,
                ),
              ),
            ),
            errorWidget: (context, url, error) => Container(
              color: Colors.black,
              child: const Icon(Icons.broken_image_outlined, color: Colors.white, size: 48),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWasteInfo(PickupRequestModel pickup) {
    final List<WasteItemModel> items = pickup.wasteItems;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Detail Sampah',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 12),
        if (items.isNotEmpty)
          ...items.map((item) {
            final category = item.category.label;
            final size = item.size.label;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  const Icon(Icons.recycling, size: 16, color: _kGreen),
                  const SizedBox(width: 8),
                  Text(
                    '$category ($size)',
                    style: const TextStyle(color: Colors.black87, fontSize: 14),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildNotesInfo(PickupRequestModel pickup) {
    final notes = pickup.additionalNotes;
    if (notes.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Catatan Tambahan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF9F9F9),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE8E8E8)),
          ),
          child: Text(
            notes,
            style: const TextStyle(fontSize: 14, color: Colors.black87),
          ),
        ),
      ],
    );
  }


  Widget _buildActionArea(PickupStatus status) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: InlineSpinner(size: 28, strokeWidth: 2.5, color: _kBlue),
        ),
      );
    }

    Widget content;
    switch (status) {
      case PickupStatus.pendingAcceptance:
        content = _buildPendingActionArea();
        break;
      case PickupStatus.inProcess:
        content = _buildInProcessActionArea();
        break;
      case PickupStatus.finished:
      case PickupStatus.cancelled:
        return const SizedBox();
      default:
        return const SizedBox();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 48),
      child: content,
    );
  }

  Widget _buildPendingActionArea() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pilih Kendaraan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
        ),
        const SizedBox(height: 4),
        const Text(
          'Tentukan kendaraan yang akan digunakan untuk penjemputan ini',
          style: TextStyle(fontSize: 12, color: Colors.black45),
        ),
        const SizedBox(height: 12),
        _buildVehicleSelector(),
        const SizedBox(height: 24),

        const Text(
          'Tindakan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _showRejectDialog,
                icon: const Icon(Icons.close, size: 18, color: Color(0xFFE57373)),
                label: const Text(
                  'Tolak',
                  style: TextStyle(color: Color(0xFFE57373), fontWeight: FontWeight.bold, fontSize: 14),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: Color(0xFFE57373), width: 1.5),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: _selectedVehicle.isNotEmpty
                      ? const LinearGradient(
                          colors: [_kBlue, _kGreen],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : null,
                  color: _selectedVehicle.isEmpty ? Colors.grey.shade300 : null,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ElevatedButton.icon(
                  onPressed: _selectedVehicle.isNotEmpty ? _acceptRequest : null,
                  icon: const Icon(Icons.check, size: 18, color: Colors.white),
                  label: const Text(
                    'Terima Request',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    disabledBackgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_selectedVehicle.isEmpty)
          const Center(
            child: Text(
              'Pilih kendaraan dulu untuk mengaktifkan tombol Terima',
              style: TextStyle(fontSize: 11, color: Colors.black38),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }

  Widget _buildInProcessActionArea() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kendaraan Penjemputan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: _kBlue.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _kBlue.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Icon(_getVehicleIcon(_selectedVehicle), color: _kBlue, size: 20),
              const SizedBox(width: 10),
              Text(
                _normalizeVehicleDisplay(_selectedVehicle),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _kBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('Sedang Berjalan', style: TextStyle(fontSize: 11, color: _kBlue, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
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
              onPressed: _markFinished,
              icon: const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
              label: const Text(
                'Tandai Selesai',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),
        ),
      ],
    );
  }


  Widget _buildVehicleSelector() {
    final vehicles = [
      {'value': 'motor_roda_tiga', 'label': 'Motor Roda Tiga', 'icon': Icons.two_wheeler},
      {'value': 'mobil_pick_up',   'label': 'Mobil Pick Up',   'icon': Icons.local_shipping},
      {'value': 'truk_kontainer',  'label': 'Truk Kontainer',  'icon': Icons.fire_truck},
    ];

    return Column(
      children: vehicles.map((v) {
        final val = v['value'] as String;
        final label = v['label'] as String;
        final icon = v['icon'] as IconData;
        final isSelected = _selectedVehicle == val;

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: () => setState(() => _selectedVehicle = val),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: isSelected ? _kBlue.withValues(alpha: 0.06) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? _kBlue : const Color(0xFFE8E8E8),
                  width: isSelected ? 1.8 : 1.2,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: _kBlue.withValues(alpha: 0.12),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : [],
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? _kBlue.withValues(alpha: 0.12)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: isSelected ? _kBlue : Colors.grey.shade500, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? _kBlue : const Color(0xFF1A1A1A),
                    ),
                  ),
                  const Spacer(),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? _kBlue : Colors.transparent,
                      border: Border.all(
                        color: isSelected ? _kBlue : Colors.grey.shade400,
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, size: 14, color: Colors.white)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.black54),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.3),
          ),
        ),
      ],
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
