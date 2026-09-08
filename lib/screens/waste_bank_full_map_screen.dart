import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';




// Token warna konsisten dengan Design System
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Model data bank sampah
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

// Layar peta interaktif layar penuh untuk melihat persebaran bank sampah
class WasteBankFullMapScreen extends StatefulWidget {
  const WasteBankFullMapScreen({super.key, this.focusedWasteBankId});

  final String? focusedWasteBankId;

  @override
  State<WasteBankFullMapScreen> createState() => _WasteBankFullMapScreenState();
}

class _WasteBankFullMapScreenState extends State<WasteBankFullMapScreen> {
  bool _isLoading = true;

  Position? _userPosition;
  List<_WasteBank> _banks = [];

  final MapController _mapController = MapController();
  late final PageController _pageController;
  int _activePage = 0;

  static const LatLng _defaultCenter = LatLng(-6.2088, 106.8456);

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      viewportFraction: 0.88,
    );
    _init();
  }

  @override
  void dispose() {
    _mapController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  // Mengambil posisi GPS dan daftar bank sampah untuk disajikan di peta
  Future<void> _init() async {
    final position = await _getLocation();
    final banks = await _fetchWasteBanks();

    if (!mounted) return;

    List<_WasteBank> sorted = banks;

    if (position != null) {
      sorted = banks
          .map((b) {
            final distanceM = Geolocator.distanceBetween(
              position.latitude,
              position.longitude,
              b.lat,
              b.lng,
            );
            return b.copyWith(distanceKm: distanceM / 1000.0);
          })
          .toList()
        ..sort((a, b) => (a.distanceKm ?? double.infinity)
            .compareTo(b.distanceKm ?? double.infinity));
    }

    int initialPage = 0;
    if (widget.focusedWasteBankId != null) {
      final idx = sorted.indexWhere((b) => b.id == widget.focusedWasteBankId);
      if (idx != -1) initialPage = idx;
    }

    setState(() {
      _userPosition = position;
      _banks = sorted;
      _activePage = initialPage;
      _isLoading = false;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_banks.isEmpty) return;

      _pageController.jumpToPage(initialPage);

      final target = _banks[initialPage];
      final center = (target.lat != 0.0 || target.lng != 0.0)
          ? LatLng(target.lat, target.lng)
          : (position != null
              ? LatLng(position.latitude, position.longitude)
              : _defaultCenter);

      _mapController.move(center, 15.0);
    });
  }

  Future<Position?> _getLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<List<_WasteBank>> _fetchWasteBanks() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('waste_banks')
          .where('is_active', isEqualTo: true)
          .get();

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
      debugPrint('WasteBankFullMapScreen: Firestore error — $e');
      return [];
    }
  }

  // Mengarahkan kamera peta ke lokasi pengguna
  void _centerOnUser() {
    if (_userPosition != null) {
      _mapController.move(
        LatLng(_userPosition!.latitude, _userPosition!.longitude),
        15.0,
      );
    }
  }

  void _onPageChanged(int page) {
    setState(() => _activePage = page);
    if (_banks.isEmpty) return;
    final bank = _banks[page];
    if (bank.lat != 0.0 || bank.lng != 0.0) {
      _mapController.move(LatLng(bank.lat, bank.lng), 15.5);
    }
  }

  LatLng get _initialMapCenter {
    if (_banks.isNotEmpty && _activePage < _banks.length) {
      final b = _banks[_activePage];
      if (b.lat != 0.0 || b.lng != 0.0) return LatLng(b.lat, b.lng);
    }
    if (_userPosition != null) {
      return LatLng(_userPosition!.latitude, _userPosition!.longitude);
    }
    return _defaultCenter;
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation<Color>(_kBlue),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          _buildFullMap(),

          // Bar navigasi atas
          Positioned(
            top: topPadding + 8,
            left: 16,
            right: 16,
            child: _buildTopBar(),
          ),

          // Tombol fokus lokasi saya
          Positioned(
            right: 16,
            bottom: 270,
            child: _buildLocationFab(),
          ),

          // Carousel kartu bank sampah di bagian bawah
          Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: _buildCardCarousel(),
          ),
        ],
      ),
    );
  }

  // Widget flutter_map untuk peta layar penuh.
  Widget _buildFullMap() {
    final userCenter = _userPosition != null
        ? LatLng(_userPosition!.latitude, _userPosition!.longitude)
        : null;

    final markers = <Marker>[
      // User location marker
      if (userCenter != null)
        Marker(
          point: userCenter,
          width: 36,
          height: 36,
          child: _UserLocationDot(),
        ),

      // Waste bank markers
      ..._banks.asMap().entries.map((entry) {
        final idx = entry.key;
        final bank = entry.value;
        return Marker(
          point: LatLng(bank.lat, bank.lng),
          width: 32,
          height: 42,
          child: _WasteBankPin(isActive: idx == _activePage),
        );
      }),
    ];

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _initialMapCenter,
        initialZoom: 14.5,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.resika.app',
        ),
        MarkerLayer(markers: markers),
      ],
    );
  }

  // Widget bar atas (tombol back dan pencarian).
  Widget _buildTopBar() {
    return Row(
      children: [
        // Back button with white circle background for contrast over map
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.arrow_back_ios_new,
              size: 20,
              color: Colors.black87,
            ),
          ),
        ),
        const SizedBox(width: 10),

        // Search bar
        Expanded(child: _buildSearchBar()),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          const Icon(Icons.search, color: Color(0xFFAAAAAA), size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              readOnly: true, // Belum ada fungsionalitas pencarian di peta layar penuh
              decoration: const InputDecoration(
                hintText: 'Cari lokasi di peta...',
                hintStyle: TextStyle(
                  color: Color(0xFFAAAAAA),
                  fontSize: 14,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ),
          const SizedBox(width: 14),
        ],
      ),
    );
  }

  // Widget tombol lokasi saya.
  Widget _buildLocationFab() {
    return GestureDetector(
      onTap: _centerOnUser,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: const Icon(Icons.my_location, color: Color(0xFF5DA1D2), size: 22),
      ),
    );
  }

  // Widget carousel kartu di bagian bawah.
  Widget _buildCardCarousel() {
    if (_banks.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 240,
      child: PageView.builder(
        controller: _pageController,
        itemCount: _banks.length,
        onPageChanged: _onPageChanged,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: _buildBankCard(_banks[index]),
          );
        },
      ),
    );
  }

  Widget _buildBankCard(_WasteBank bank) {
    // Placeholder image using picsum keyed by a stable hash of bank name
    final imageIndex = bank.name.hashCode.abs() % 100 + 10;
    final imageUrl = 'https://picsum.photos/seed/$imageIndex/400/200';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Foto dengan lencana jarak.
          Stack(
            children: [
              // Photo
              SizedBox(
                height: 110,
                width: double.infinity,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, e2, err) => Container(
                    color: const Color(0xFFD0E8F5),
                    child: const Center(
                      child: Icon(
                        Icons.image_outlined,
                        color: Colors.white54,
                        size: 32,
                      ),
                    ),
                  ),
                  loadingBuilder: (_, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      color: const Color(0xFFE8F4E8),
                      child: const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(_kBlue),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Distance badge (top-right of photo)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    bank.distanceLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Konten detail kartu.
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name
                  Text(
                    bank.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),

                  // Stars + Lorem Ipsum label
                  Row(
                    children: [
                      ...List.generate(
                        5,
                        (_) => const Icon(
                          Icons.star,
                          size: 14,
                          color: Color(0xFFFFC107),
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        '(Lorem Ipsum)',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF888888),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Address
                  Expanded(
                    child: Text(
                      bank.address,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF555555),
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  // Directions button (full-width gradient)
                  _buildDirectionsButton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDirectionsButton() {
    return GestureDetector(
      onTap: () {
        // TODO: Open navigation to this waste bank (e.g. via url_launcher + Google Maps)
        debugPrint('Directions tapped');
      },
      child: Container(
        width: double.infinity,
        height: 36,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_kBlue, _kGreen],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text(
            'Directions',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}

// Marker titik lokasi pengguna di peta
class _UserLocationDot extends StatelessWidget {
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
              blurRadius: 10,
              spreadRadius: 3,
            ),
          ],
        ),
      ),
    );
  }
}

// Marker pin lokasi Bank Sampah
class _WasteBankPin extends StatelessWidget {
  const _WasteBankPin({required this.isActive});
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PinPainter(
        isActive ? const Color(0xFF5DA1D2) : const Color(0xFF66B054),
        scale: isActive ? 1.25 : 1.0,
      ),
      size: const Size(22, 30),
    );
  }
}

// Custom painter untuk menggambar pin peta
class _PinPainter extends CustomPainter {
  const _PinPainter(this.color, {this.scale = 1.0});
  final Color color;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(-size.width / 2, -size.height / 2);

    final paint = Paint()..color = color;
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final r = size.width / 2;
    final cx = size.width / 2;
    final cy = size.height * 0.40;

    // Shadow
    final shadowPaint = Paint()
      ..color = Colors.black26
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    canvas.drawCircle(Offset(cx + 1, cy + 1), r, shadowPaint);

    // Teardrop body — use ui.Path to avoid conflict with flutter_map's Path<LatLng>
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

    // Circle head
    canvas.drawCircle(Offset(cx, cy), r, paint);
    canvas.drawCircle(Offset(cx, cy), r, borderPaint);

    // White dot inside
    canvas.drawCircle(Offset(cx, cy), r * 0.38, Paint()..color = Colors.white);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PinPainter old) =>
      old.color != color || old.scale != scale;
}
