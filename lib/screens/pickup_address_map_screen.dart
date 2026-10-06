import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

class _SearchResult {
  final String displayName;
  final double lat;
  final double lng;

  const _SearchResult({
    required this.displayName,
    required this.lat,
    required this.lng,
  });

  factory _SearchResult.fromJson(Map<String, dynamic> json) {
    return _SearchResult(
      displayName: json['display_name'] as String? ?? '',
      lat: double.tryParse(json['lat'] as String? ?? '0') ?? 0,
      lng: double.tryParse(json['lon'] as String? ?? '0') ?? 0,
    );
  }
}

class PickupAddressMapScreen extends ConsumerStatefulWidget {
  const PickupAddressMapScreen({
    super.key,
    this.initialAddress,
    this.initialLatLng,
  });

  final String? initialAddress;
  final LatLng? initialLatLng;

  @override
  ConsumerState<PickupAddressMapScreen> createState() => _PickupAddressMapScreenState();
}

class _PickupAddressMapScreenState extends ConsumerState<PickupAddressMapScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  static const LatLng _defaultCenter = LatLng(-6.2088, 106.8456);

  LatLng _centerPoint = _defaultCenter;
  String _currentAddress = 'Memuat alamat...';
  bool _isLoadingAddress = false;
  bool _isLoadingLocation = false;

  List<_SearchResult> _searchResults = [];
  bool _isSearching = false;
  bool _showResults = false;

  Timer? _debounceTimer;
  Timer? _searchDebounceTimer;

  @override
  void initState() {
    super.initState();
    if (widget.initialLatLng != null) {
      _centerPoint = widget.initialLatLng!;
      if (widget.initialAddress != null && widget.initialAddress!.isNotEmpty) {
        _currentAddress = widget.initialAddress!;
      } else {
        _reverseGeocode(_centerPoint);
      }
    } else if (widget.initialAddress != null && widget.initialAddress!.isNotEmpty) {
      _initFromInitialAddress(widget.initialAddress!);
    } else {
      _reverseGeocode(_centerPoint);
    }
  }

  Future<void> _initFromInitialAddress(String address) async {
    setState(() => _isLoadingAddress = true);
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search'
        '?q=${Uri.encodeComponent(address)}'
        '&format=json&limit=1&accept-language=id',
      );
      final response = await http.get(uri, headers: {'User-Agent': 'ResikaApp/1.0'});
      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List<dynamic>;
        if (data.isNotEmpty) {
          final result = _SearchResult.fromJson(data.first as Map<String, dynamic>);
          final point = LatLng(result.lat, result.lng);
          setState(() {
            _centerPoint = point;
            _currentAddress = address;
            _isLoadingAddress = false;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _mapController.move(point, 16.0);
          });
          return;
        }
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _isLoadingAddress = false);
      _reverseGeocode(_centerPoint);
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _debounceTimer?.cancel();
    _searchDebounceTimer?.cancel();
    super.dispose();
  }

  void _onMapEvent(MapEvent event) {
    if (event is MapEventMove || event is MapEventFlingAnimation) {
      final newCenter = event.camera.center;
      setState(() {
        _centerPoint = newCenter;
        _isLoadingAddress = true;
      });

      _debounceTimer?.cancel();
      _debounceTimer = Timer(const Duration(milliseconds: 800), () {
        _reverseGeocode(newCenter);
      });
    }
  }

  Future<void> _reverseGeocode(LatLng point) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?lat=${point.latitude}&lon=${point.longitude}'
        '&format=json&accept-language=id',
      );
      final response = await http.get(
        uri,
        headers: {'User-Agent': 'ResikaApp/1.0'},
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final address = data['display_name'] as String? ?? 'Alamat tidak ditemukan';
        setState(() {
          _currentAddress = address;
          _isLoadingAddress = false;
        });
      } else {
        setState(() {
          _currentAddress = 'Tidak dapat menentukan alamat';
          _isLoadingAddress = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _currentAddress = 'Tidak dapat menentukan alamat';
        _isLoadingAddress = false;
      });
    }
  }

  Future<void> _searchAddress(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _showResults = false;
      });
      return;
    }

    setState(() => _isSearching = true);

    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search'
        '?q=${Uri.encodeComponent(query)}'
        '&format=json&limit=5&accept-language=id',
      );
      final response = await http.get(
        uri,
        headers: {'User-Agent': 'ResikaApp/1.0'},
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List<dynamic>;
        setState(() {
          _searchResults = data
              .map((e) => _SearchResult.fromJson(e as Map<String, dynamic>))
              .toList();
          _showResults = true;
          _isSearching = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSearching = false);
    }
  }

  void _onSearchResultSelected(_SearchResult result) {
    final point = LatLng(result.lat, result.lng);
    _searchController.text = result.displayName;
    _searchFocusNode.unfocus();
    setState(() {
      _centerPoint = point;
      _currentAddress = result.displayName;
      _showResults = false;
      _searchResults = [];
    });
    _mapController.move(point, 16.0);
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Izin lokasi diperlukan untuk menggunakan fitur ini.'),
            ),
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      if (!mounted) return;

      final point = LatLng(position.latitude, position.longitude);
      setState(() {
        _centerPoint = point;
        _isLoadingAddress = true;
        _searchController.clear();
        _showResults = false;
      });
      _mapController.move(point, 16.0);
      await _reverseGeocode(point);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mendapatkan lokasi. Pastikan GPS aktif.')),
      );
    } finally {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  void _onConfirmLocation() {
    Navigator.of(context).pop({
      'address': _currentAddress,
      'latLng':  _centerPoint,
    });
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          _buildMap(),

          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topPadding + 110,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.5),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            top: topPadding + 8,
            left: 16,
            right: 16,
            child: _buildTopBar(),
          ),

          if (_showResults && _searchResults.isNotEmpty)
            Positioned(
              top: topPadding + 68,
              left: 16,
              right: 16,
              child: _buildSearchResultsDropdown(),
            ),

          const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.location_on, size: 40, color: _kBlue),
                SizedBox(
                  width: 8,
                  height: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomPanel(),
          ),
        ],
      ),
    );
  }

  Widget _buildMap() {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _centerPoint,
        initialZoom: 15.0,
        onMapEvent: _onMapEvent,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.resika.app',
        ),
      ],
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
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

        Expanded(
          child: Container(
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
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              decoration: InputDecoration(
                hintText: 'Cari alamat...',
                hintStyle: const TextStyle(
                  color: Color(0xFFAAAAAA),
                  fontSize: 14,
                ),
                prefixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(13),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(_kBlue),
                          ),
                        ),
                      )
                    : const Icon(Icons.search, color: Color(0xFFAAAAAA), size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded,
                            color: Color(0xFFAAAAAA), size: 20),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _showResults = false;
                            _searchResults = [];
                          });
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
              ),
              style: const TextStyle(
                color: Color(0xFFAAAAAA),
                fontSize: 14,
              ),
              onChanged: (value) {
                _searchDebounceTimer?.cancel();
                _searchDebounceTimer =
                    Timer(const Duration(milliseconds: 500), () {
                  _searchAddress(value);
                });
                setState(() {});
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResultsDropdown() {
    return Container(
      constraints: const BoxConstraints(maxHeight: 240),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ListView.separated(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          itemCount: _searchResults.length,
          separatorBuilder: (_, idx) => const Divider(height: 1, indent: 16),
          itemBuilder: (_, index) {
            final result = _searchResults[index];
            return InkWell(
              onTap: () => _onSearchResultSelected(result),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const Icon(Icons.place_outlined, color: _kBlue, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        result.displayName,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF1A1A1A),
                          height: 1.4,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBottomPanel() {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomPadding + 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lokasi yang Dipilih',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFFAAAAAA),
              letterSpacing: 0.4,
            ),
          ),

          const SizedBox(height: 6),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(Icons.location_on_rounded, color: _kBlue, size: 18),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _isLoadingAddress
                    ? _buildAddressSkeleton()
                    : Text(
                        _currentAddress,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: Color(0xFF1A1A1A),
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          GestureDetector(
            onTap: _isLoadingLocation ? null : _useCurrentLocation,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F7FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kBlue.withValues(alpha: 0.3), width: 1),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _isLoadingLocation
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(_kBlue),
                          ),
                        )
                      : const Icon(
                          Icons.my_location_rounded,
                          color: _kBlue,
                          size: 18,
                        ),
                  const SizedBox(width: 8),
                  Text(
                    _isLoadingLocation
                        ? 'Mendapatkan lokasi...'
                        : 'Gunakan lokasi saat ini',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _kBlue,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          GestureDetector(
            onTap: _isLoadingAddress ? null : _onConfirmLocation,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                gradient: _isLoadingAddress
                    ? null
                    : const LinearGradient(
                        colors: [_kBlue, _kGreen],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                color: _isLoadingAddress ? const Color(0xFFE0E0E0) : null,
                borderRadius: BorderRadius.circular(12),
                boxShadow: _isLoadingAddress
                    ? []
                    : [
                        BoxShadow(
                          color: _kBlue.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Center(
                child: Text(
                  'Konfirmasi Lokasi',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: _isLoadingAddress
                        ? Colors.grey.shade500
                        : Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressSkeleton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          height: 13,
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 160,
          height: 13,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    );
  }


}
