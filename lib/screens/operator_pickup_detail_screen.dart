import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/tracking_simulator.dart';
import '../widgets/resika_page_header.dart';

const Color _kBlue = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

class OperatorPickupDetailScreen extends StatefulWidget {
  const OperatorPickupDetailScreen({super.key, required this.requestId});

  final String requestId;

  @override
  State<OperatorPickupDetailScreen> createState() => _OperatorPickupDetailScreenState();
}

class _OperatorPickupDetailScreenState extends State<OperatorPickupDetailScreen> {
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


  /// Terima request: simpan kendaraan + ubah status ke in_process
  Future<void> _acceptRequest() async {
    if (_isLoading) return;
    if (_selectedVehicle.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih jenis kendaraan terlebih dahulu'),
          backgroundColor: Color(0xFFE57373),
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      await FirebaseFirestore.instance
          .collection('pickup_requests')
          .doc(widget.requestId)
          .update({
        'status': 'in_process',
        'vehicle_type': _selectedVehicle,
        'assigned_operator_id': uid,
        'updated_at': FieldValue.serverTimestamp(),
      });
      TrackingSimulator.instance.startForRequest(widget.requestId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Request diterima. Penjemputan sedang berjalan.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menerima request. Coba lagi.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Tolak request: tampilkan dialog alasan → ubah status ke cancelled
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
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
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
        final uid = FirebaseAuth.instance.currentUser?.uid;
        await FirebaseFirestore.instance
            .collection('pickup_requests')
            .doc(widget.requestId)
            .update({
          'status': 'cancelled',
          'cancellation_reason': reasonController.text.trim(),
          'assigned_operator_id': uid,
          'updated_at': FieldValue.serverTimestamp(),
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Request berhasil ditolak.')),
          );
          Navigator.of(context).pop();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gagal menolak request. Coba lagi.')),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
    reasonController.dispose();
  }

  /// Tandai penjemputan selesai
  Future<void> _markFinished() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('pickup_requests')
          .doc(widget.requestId)
          .update({
        'status': 'finished',
        'updated_at': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Penjemputan berhasil ditandai selesai.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memperbarui status. Coba lagi.')),
        );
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
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tidak dapat membuka aplikasi telepon')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Terjadi kesalahan saat memanggil')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Header — identik dengan recycling_screen.dart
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
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('pickup_requests').doc(widget.requestId).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || !snapshot.data!.exists) {
                  return const Center(child: Text('Data tidak ditemukan.'));
                }

                final data = snapshot.data!.data() as Map<String, dynamic>;
                final status = data['status'] ?? 'pending_acceptance';
                final List<dynamic> rawPhotos = data['waste_photo_urls'] ?? [];
                // Inisialisasi kendaraan dari Firestore jika belum dipilih lokal
                final savedVehicle = (data['vehicle_type'] as String?) ?? '';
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
                      // Carousel foto sampah (jika ada) — tampil paling atas
                      if (rawPhotos.isNotEmpty) _buildPhotoCarousel(rawPhotos),

                      // Badge status — di bawah foto
                      _buildStatusHeader(status),
                      const SizedBox(height: 20),

                      _buildResidentInfo(data),
                      const SizedBox(height: 24),
                      
                      _buildScheduleAndLocationInfo(data),
                      const SizedBox(height: 24),
                      
                      _buildWasteInfo(data),
                      const SizedBox(height: 24),
                      
                      _buildNotesInfo(data),

                      // Area aksi — kontekstual berdasarkan status (padding sudah di-handle di dalam)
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

  Widget _buildStatusHeader(String status) {
    Color statusColor = Colors.blue;
    String statusText = 'Menunggu Konfirmasi';
    
    if (status == 'in_process') {
      statusColor = Colors.orange;
      statusText = 'Sedang Berjalan';
    } else if (status == 'finished' || status == 'success') {
      statusColor = Colors.green;
      statusText = 'Penjemputan Selesai';
    } else if (status == 'cancelled' || status == 'delayed') {
      statusColor = Colors.red;
      statusText = status == 'cancelled' ? 'Dibatalkan' : 'Tertunda';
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

  Widget _buildResidentInfo(Map<String, dynamic> data) {
    final userName = data['user_name'] ?? 'Warga';
    final userPhone = data['user_phone'] ?? '-';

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

  Widget _buildScheduleAndLocationInfo(Map<String, dynamic> data) {
    final address = data['pickup_address'] ?? '-';
    final timeSlot = data['scheduled_time_slot'] ?? '-';
    final vehicleType = data['vehicle_type'] ?? '-';
    
    final Timestamp? ts = data['scheduled_date'] as Timestamp?;
    final String scheduledDate = ts != null ? _formatDate(ts.toDate()) : '-';
    
    // Gunakan slot waktu jika ada, jika tidak, ekstrak waktu dari scheduled_date
    final String scheduledTime = (timeSlot != '-') ? timeSlot : (ts != null ? _formatTime(ts.toDate()) : '-');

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

  /// Carousel foto sampah — full-width persegi panjang dengan dot indicator
  Widget _buildPhotoCarousel(List<dynamic> rawPhotos) {
    final pageController = PageController();

    return Column(
      children: [
        // Carousel full-width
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
                    placeholder: (context, url) => Container(
                      color: Colors.grey.shade100,
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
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

        // Dot indicator (hanya tampil jika lebih dari 1 foto)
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

        // Label keterangan di bawah carousel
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

  /// Tampilkan foto penuh di dialog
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
            placeholder: (context, url) => Container(
              color: Colors.black,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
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

  Widget _buildWasteInfo(Map<String, dynamic> data) {
    final List<dynamic> rawItems = data['waste_items'] ?? [];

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
        if (rawItems.isNotEmpty)
          ...rawItems.map((item) {
            if (item is Map) {
              final category = item['category'] ?? '-';
              final size = item['size'] ?? '-';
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
            }
            return const SizedBox();
          }),
      ],
    );
  }

  Widget _buildNotesInfo(Map<String, dynamic> data) {
    final notes = data['additional_notes'] ?? '';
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

  // ─── AREA AKSI KONTEKSTUAL ─────────────────────────────────────────────────

  /// Render berbeda berdasarkan status saat ini
  Widget _buildActionArea(String status) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    Widget content;
    switch (status) {
      case 'pending_acceptance':
        content = _buildPendingActionArea();
        break;
      case 'in_process':
        content = _buildInProcessActionArea();
        break;
      case 'finished':
      case 'success':
      case 'cancelled':
        return const SizedBox();
      default:
        return const SizedBox();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 48),
      child: content,
    );
  }

  /// Status pending: Pilih kendaraan + Terima + Tolak
  Widget _buildPendingActionArea() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Pilih Kendaraan ──────────────────────────────────────────────────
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

        // ── Tombol Aksi ──────────────────────────────────────────────────────
        const Text(
          'Tindakan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            // Tombol Tolak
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
            // Tombol Terima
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

  /// Status in_process: Tampilkan kendaraan terpilih + tombol Selesai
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
              Icon(Icons.local_shipping_outlined, color: _kBlue, size: 20),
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


  /// Selector 3 pilihan kendaraan (radio-style chip)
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
