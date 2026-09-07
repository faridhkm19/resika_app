import 'dart:convert';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../widgets/resika_page_header.dart';
import 'waste_bank_full_map_screen.dart';

// Token warna konsisten dengan Design System
const Color _kBlue = Color(0xFF5DA1D2);

// Model data titik bank sampah
class _WasteBank {
  const _WasteBank({
    required this.id,
    required this.name,
    required this.address,
    required this.operatingHours,
    required this.lat,
    required this.lng,
    this.distanceKm,
  });

  final String id;
  final String name;
  final String address;
  final String operatingHours;
  final double lat;
  final double lng;
  final double? distanceKm;

  _WasteBank copyWith({double? distanceKm}) => _WasteBank(
    id: id,
    name: name,
    address: address,
    operatingHours: operatingHours,
    lat: lat,
    lng: lng,
    distanceKm: distanceKm ?? this.distanceKm,
  );

  String get distanceLabel {
    if (distanceKm == null) return '—';
    if (distanceKm! < 1.0) {
      return '${(distanceKm! * 1000).toStringAsFixed(0)} M';
    }
    return '${distanceKm!.toStringAsFixed(2)} KM';
  }
}

// Layar direktori daftar bank sampah dan TPS terdekat
class WasteBankDirectoryScreen extends StatefulWidget {
  const WasteBankDirectoryScreen({super.key});

  @override
  State<WasteBankDirectoryScreen> createState() =>
      _WasteBankDirectoryScreenState();
}

class _WasteBankDirectoryScreenState extends State<WasteBankDirectoryScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  bool _firestoreError = false;

  Position? _userPosition;
  List<_WasteBank> _banks = [];

  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  LatLng? _searchLocation;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _sortBanksBy(LatLng location) {
    if (!mounted) return;
    setState(() {
      _banks =
          _banks.map((b) {
            final distanceM = Geolocator.distanceBetween(
              location.latitude,
              location.longitude,
              b.lat,
              b.lng,
            );
            return b.copyWith(distanceKm: distanceM / 1000.0);
          }).toList()..sort(
            (a, b) => (a.distanceKm ?? double.infinity).compareTo(
              b.distanceKm ?? double.infinity,
            ),
          );
    });
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      if (_userPosition != null) {
        _sortBanksBy(LatLng(_userPosition!.latitude, _userPosition!.longitude));
        setState(() => _searchLocation = null);
        _mapController.move(
          LatLng(_userPosition!.latitude, _userPosition!.longitude),
          13.5,
        );
      }
      return;
    }

    setState(() => _isSearching = true);
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(query)}&format=json&limit=1',
      );
      final response = await http.get(
        uri,
        headers: {'User-Agent': 'com.resika.app'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        if (data.isNotEmpty) {
          final lat = double.tryParse(data[0]['lat'] ?? '');
          final lon = double.tryParse(data[0]['lon'] ?? '');
          if (lat != null && lon != null) {
            final loc = LatLng(lat, lon);
            setState(() {
              _searchLocation = loc;
            });
            _sortBanksBy(loc);
            _mapController.move(loc, 13.5);
          }
        }
      }
    } catch (e) {
      debugPrint('Geocoding error: $e');
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  // Mengambil posisi pengguna dan data bank sampah aktif dari Firestore
  Future<void> _init() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _firestoreError = false;
    });

    final position = await _requestLocation();
    final banks = await _fetchWasteBanks();

    if (!mounted) return;

    if (position != null) {
      setState(() {
        _userPosition = position;
        _banks = banks;
      });
      _sortBanksBy(LatLng(position.latitude, position.longitude));
      setState(() => _isLoading = false);
    } else {
      setState(() {
        _banks = banks;
        _isLoading = false;
      });
    }
  }

  // Meminta izin akses GPS perangkat
  Future<Position?> _requestLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        if (mounted) {
          setState(() => _errorMessage = 'location_denied');
        }
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (e) {
      debugPrint('WasteBankDirectoryScreen: location error — $e');
      return null;
    }
  }

  // Mengambil daftar bank sampah aktif dari Firestore
  Future<List<_WasteBank>> _fetchWasteBanks() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('waste_banks')
          .where('is_active', isEqualTo: true)
          .get();

      if (mounted) setState(() => _firestoreError = false);

      return snapshot.docs.map((doc) {
        final data = doc.data();
        final geoPoint = data['location_geopoint'] as GeoPoint?;
        return _WasteBank(
          id: doc.id,
          name: (data['name'] as String?) ?? 'Bank Sampah',
          address: (data['address'] as String?) ?? '',
          operatingHours: (data['operating_hours'] as String?) ?? '',
          lat: geoPoint?.latitude ?? 0.0,
          lng: geoPoint?.longitude ?? 0.0,
        );
      }).toList();
    } catch (e) {
      debugPrint('WasteBankDirectoryScreen: Firestore error — $e');
      if (mounted) setState(() => _firestoreError = true);
      return [];
    }
  }

  // Membuka peta interaktif penuh bank sampah
  void _openFullMap({String? focusedId}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WasteBankFullMapScreen(focusedWasteBankId: focusedId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: ResikaPageHeader(
                title: 'Bank Sampah',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),

            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(_kBlue),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSearchBar(),
          const SizedBox(height: 24),

          const Text(
            'Lokasi Terdekat',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 12),

          if (_errorMessage == 'location_denied')
            _buildPermissionDeniedCard()
          else
            _buildMapPreview(),

          const SizedBox(height: 20),

          if (_firestoreError)
            _buildFirestoreErrorCard()
          else if (_banks.isEmpty)
            _buildEmptyState()
          else
            _buildBankList(),
        ],
      ),
    );
  }

  // Widget kotak pencarian lokasi
  Widget _buildSearchBar() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(color: const Color(0xFFE8E8E8), width: 1.0),
      ),
      child: TextField(
        controller: _searchController,
        onSubmitted: _performSearch,
        style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A1A)),
        decoration: InputDecoration(
          hintText: 'Ketik lokasi, lalu tekan cari...',
          hintStyle: const TextStyle(color: Color(0xFFAAAAAA), fontSize: 14),
          prefixIcon: const Icon(
            Icons.search,
            color: Color(0xFFAAAAAA),
            size: 20,
          ),
          suffixIcon: _isSearching
              ? const Padding(
                  padding: EdgeInsets.all(14.0),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : null,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  // Widget preview peta mini bank sampah
  Widget _buildMapPreview() {
    final center =
        _searchLocation ??
        (_userPosition != null
            ? LatLng(_userPosition!.latitude, _userPosition!.longitude)
            : const LatLng(-6.2088, 106.8456));

    final markers = <Marker>[
      if (_searchLocation != null)
        Marker(
          point: _searchLocation!,
          width: 36,
          height: 36,
          child: const Icon(
            Icons.location_on,
            color: Color(0xFFE53935),
            size: 36,
          ),
        )
      else if (_userPosition != null)
        Marker(point: center, width: 36, height: 36, child: _UserLocationPin()),

      ..._banks.map(
        (bank) => Marker(
          point: LatLng(bank.lat, bank.lng),
          width: 28,
          height: 36,
          child: _WasteBankPin(),
        ),
      ),
    ];

    return GestureDetector(
      onTap: () => _openFullMap(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          height: 190,
          child: AbsorbPointer(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: 13.5,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.resika.app',
                ),
                MarkerLayer(markers: markers),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Tampilan ketika izin lokasi ditolak pengguna
  Widget _buildPermissionDeniedCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8F8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8E8E8), width: 1.0),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.location_off_outlined,
            size: 40,
            color: Color(0xFFAAAAAA),
          ),
          const SizedBox(height: 12),
          const Text(
            'Aktifkan izin lokasi untuk melihat\nbank sampah terdekat',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF555555),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () async {
              await Geolocator.openAppSettings();
            },
            icon: const Icon(Icons.settings_outlined, size: 18),
            label: const Text('Buka Pengaturan'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kBlue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Tampilan ketika terjadi kegagalan jaringan atau Firestore
  Widget _buildFirestoreErrorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFCDD2), width: 1.0),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 40,
            color: Color(0xFFE57373),
          ),
          const SizedBox(height: 12),
          const Text(
            'Gagal memuat data bank sampah.\nPeriksa koneksi internet atau izin akses Firestore.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF555555),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _init,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Coba Lagi'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kBlue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Tampilan ketika daftar bank sampah kosong
  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Text(
          'Tidak ada bank sampah yang ditemukan.',
          style: TextStyle(fontSize: 14, color: Color(0xFF888888)),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  // Daftar kartu bank sampah
  Widget _buildBankList() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _banks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _buildBankCard(_banks[index]),
    );
  }

  Widget _buildBankCard(_WasteBank bank) {
    return GestureDetector(
      onTap: () => _openFullMap(focusedId: bank.id),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE8E8E8), width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              bank.name,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 4),

            Text(
              bank.address,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF888888),
                height: 1.45,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                _buildInfoChip(
                  icon: Icons.social_distance_outlined,
                  label: bank.distanceLabel,
                ),
                const SizedBox(width: 16),

                if (bank.operatingHours.isNotEmpty)
                  _buildInfoChip(
                    icon: Icons.access_time_rounded,
                    label: bank.operatingHours,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip({required IconData icon, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFF5DA1D2)),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF555555),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// Marker penanda posisi pengguna saat ini
class _UserLocationPin extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF5DA1D2),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5DA1D2).withValues(alpha: 0.45),
              blurRadius: 8,
              spreadRadius: 2,
            ),
          ],
        ),
      ),
    );
  }
}

// Marker pin lokasi Bank Sampah di peta
class _WasteBankPin extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _PinPainter(_kBlue), size: const Size(20, 28));
  }
}

// Custom painter untuk menggambar pin Bank Sampah
class _PinPainter extends CustomPainter {
  const _PinPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final r = size.width / 2;
    final cx = size.width / 2;
    final cy = r;

    final shadowPaint = Paint()
      ..color = Colors.black26
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    canvas.drawCircle(Offset(cx + 1, cy + 1), r, shadowPaint);

    final path = ui.Path()
      ..moveTo(cx, size.height)
      ..lineTo(cx - r * 0.55, cy + r * 0.65)
      ..arcToPoint(
        Offset(cx + r * 0.55, cy + r * 0.65),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..close();
    canvas.drawPath(path, paint);

    canvas.drawCircle(Offset(cx, cy), r, paint);
    canvas.drawCircle(Offset(cx, cy), r, borderPaint);

    canvas.drawCircle(Offset(cx, cy), r * 0.38, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _PinPainter old) => old.color != color;
}
