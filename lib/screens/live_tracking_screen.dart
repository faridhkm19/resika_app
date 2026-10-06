import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:resika_app/widgets/resika_page_header.dart';

import '../features/pickup/providers/pickup_notifiers.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/resicoin/providers/resicoin_notifiers.dart';
import '../features/pickup/services/tracking_simulator.dart';
import '../core/utils/app_enums.dart';

const Color _kBlue = Color(0xFF5DA1D2);

class LiveTrackingScreen extends ConsumerStatefulWidget {
  const LiveTrackingScreen({
    super.key,
    required this.requestId,
    required this.requestData,
  });

  final String requestId;
  final Map<String, dynamic> requestData;

  @override
  ConsumerState<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends ConsumerState<LiveTrackingScreen> {
  final MapController _mapController = MapController();

  LatLng? _destination;
  LatLng? _origin;
  LatLng? _vehiclePosition;
  bool _isReturning = false;
  String _statusText = 'Menyiapkan simulasi...';

  int _etaMinutes = 0;
  bool _isInitializing = true;
  String _tpsName = 'TPS Terdekat';
  String _tpsAddress = '';

  StreamSubscription<QuerySnapshot>? _trackingSubscription;
  StreamSubscription<DocumentSnapshot>? _requestSubscription;

  late Map<String, dynamic> _requestData;

  @override
  void initState() {
    super.initState();
    _requestData = Map.from(widget.requestData);

    final rawGeo = widget.requestData['pickup_location_geopoint'];
    if (rawGeo is GeoPoint) {
      _destination = LatLng(rawGeo.latitude, rawGeo.longitude);
    } else {
      _destination = const LatLng(-6.2088, 106.8456);
    }
    _origin = LatLng(_destination!.latitude + 0.018, _destination!.longitude);
    final initialDist = TrackingSimulator.haversineKm(_origin!, _destination!);
    _etaMinutes = (initialDist * 5).ceil().clamp(1, 60);
    _statusText = 'Menjemput sampah dalam';

    _listenToTrackingLogs();
    _initialize();
    _listenToRequestDoc();
  }

  @override
  void dispose() {
    _trackingSubscription?.cancel();
    _requestSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initialize() async {
    final rawGeo = widget.requestData['pickup_location_geopoint'];
    final LatLng dest;

    if (rawGeo == null || rawGeo is! GeoPoint) {
      dest = const LatLng(-6.2088, 106.8456);
    } else {
      dest = LatLng(rawGeo.latitude, rawGeo.longitude);
    }

    final tpsData = await TrackingSimulator.findNearestTpsData(dest);
    final String tpsName;
    final String tpsAddr;
    final LatLng origin;

    if (tpsData != null) {
      tpsName = tpsData['name'] as String? ?? 'TPS Terdekat';
      tpsAddr = tpsData['address'] as String? ?? '';
      final geo = tpsData['location'] as GeoPoint;
      origin = LatLng(geo.latitude, geo.longitude);
    } else {
      tpsName = 'TPS Terdekat';
      tpsAddr = '';
      origin = LatLng(dest.latitude + 0.018, dest.longitude);
    }

    if (!mounted) return;
    setState(() {
      _destination = dest;
      _origin = origin;
      _vehiclePosition ??= origin;
      _tpsName = tpsName;
      _tpsAddress = tpsAddr;
      _isInitializing = false;

      // Hitung estimasi waktu tiba
      final currentPos = _vehiclePosition ?? origin;
      final target = _isReturning ? origin : dest;
      final dist = TrackingSimulator.haversineKm(currentPos, target);
      _etaMinutes = (dist * 5).ceil().clamp(1, 60);
      _statusText = _isReturning
          ? 'Membawa sampah dalam'
          : 'Menjemput sampah dalam';
    });

    try {
      _mapController.move(_vehiclePosition ?? origin, 14.0);
    } catch (_) {}

    final initialStatus = widget.requestData['status'] as String?;
    if (initialStatus == 'in_process') {
      await TrackingSimulator.instance.start(
        requestId: widget.requestId,
        destination: dest,
        origin: origin,
        totalSteps: 40,
        intervalSeconds: 3,
      );
    }

    _listenToTrackingLogs();
  }

  void _listenToRequestDoc() {
    _requestSubscription = FirebaseFirestore.instance
        .collection('pickup_requests')
        .doc(widget.requestId)
        .snapshots()
        .listen((snap) async {
          if (!mounted || !snap.exists) return;

          final data = snap.data() as Map<String, dynamic>;
          final newStatus = (data['status'] as String?) ?? '';
          final oldStatus = (_requestData['status'] as String?) ?? '';

          setState(() {
            _requestData = data;
          });

          if (newStatus == 'cancelled' || newStatus == 'finished') {
            TrackingSimulator.instance.stop(requestId: widget.requestId);
          }

          // Berikan reward koin ke user saat status baru berubah menjadi finished
          if (newStatus == 'finished' && oldStatus != 'finished') {
            final uid = ref.read(currentUserProvider).valueOrNull?.id ?? '';
            if (uid.isNotEmpty) {
              final coinsAwarded = await ref
                  .read(resiCoinActionsProvider.notifier)
                  .earnPickupReward(
                    requestId: widget.requestId,
                    userId: uid,
                  );
              if (coinsAwarded > 0 && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Penjemputan selesai! +$coinsAwarded ResiCoins ditambahkan.'),
                    backgroundColor: const Color(0xFF66B054),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            }
          }

          // Mulai pelacakan jika pesanan diproses
          if (newStatus == 'in_process' && oldStatus != 'in_process') {
            _listenToTrackingLogs();

            LatLng dest = _destination ?? const LatLng(-6.2088, 106.8456);
            if (_destination == null &&
                data['pickup_location_geopoint'] is GeoPoint) {
              final gp = data['pickup_location_geopoint'] as GeoPoint;
              dest = LatLng(gp.latitude, gp.longitude);
            }
            LatLng orig =
                _origin ?? LatLng(dest.latitude + 0.018, dest.longitude);

            await TrackingSimulator.instance.start(
              requestId: widget.requestId,
              destination: dest,
              origin: orig,
              totalSteps: 40,
              intervalSeconds: 3,
            );
          }
        });
  }

  void _listenToTrackingLogs() {
    if (_trackingSubscription != null) return;
    _trackingSubscription = FirebaseFirestore.instance
        .collection('pickup_requests')
        .doc(widget.requestId)
        .collection('tracking_logs')
        .orderBy('timestamp', descending: true)
        .limit(1)
        .snapshots()
        .listen((snap) {
          if (!mounted || snap.docs.isEmpty) return;

          final data = snap.docs.first.data();
          final geo = data['vehicle_geopoint'] as GeoPoint?;
          if (geo == null) return;

          final newPos = LatLng(geo.latitude, geo.longitude);
          final isRet = (data['status'] as String?) == 'returning';

          final dest = _destination ?? const LatLng(-6.2088, 106.8456);
          final orig = _origin ?? LatLng(dest.latitude + 0.018, dest.longitude);
          final target = isRet ? orig : dest;
          final dist = TrackingSimulator.haversineKm(newPos, target);
          final eta = (dist * 5).ceil().clamp(1, 60);

          setState(() {
            _vehiclePosition = newPos;
            _isReturning = isRet;
            _statusText = isRet
                ? 'Membawa sampah dalam'
                : 'Menjemput sampah dalam';
            _etaMinutes = eta;
          });
          try {
            _mapController.move(newPos, 14.0);
          } catch (_) {
          }
        });
  }

  // Hitung distance tidak diperlukan manual lagi karena ada haversineKm di TrackingSimulator

  @override
  Widget build(BuildContext context) {
    final data = _requestData;
    final address = (data['pickup_address'] as String?) ?? '-';
    final rawVehicle = (data['vehicle_type'] as String?) ?? '-';
    String vehicleType = rawVehicle;
    if (rawVehicle == 'motor_roda_tiga' || rawVehicle == 'motor_tiga_roda') vehicleType = 'Motor Roda Tiga';
    if (rawVehicle == 'mobil_pick_up' || rawVehicle == 'mobil_pickup') vehicleType = 'Mobil Pick Up';
    if (rawVehicle == 'truk_kontainer') vehicleType = 'Truk Kontainer';

    final paymentMethod = (data['payment_method'] as String?) ?? 'Cash';
    final priceEstimate = ((data['price_estimate'] as num?) ?? 0).toInt();

    final opStr = data['operator_name'] as String?;
    final operatorName = (opStr != null && opStr.isNotEmpty)
        ? opStr
        : 'Petugas TPS';

    final bookingId = widget.requestId;
    final shortId = 'F-${bookingId.substring(0, 10).toUpperCase()}';

    final status = (data['status'] as String?) ?? 'scheduled';
    final isWaiting = status == 'scheduled' || status == 'pending_acceptance';
    final isCancelled = status == 'cancelled';
    final Timestamp? scheduledTs = data['scheduled_date'] as Timestamp?;
    final String scheduledDateStr = scheduledTs != null
        ? _formatTimestamp(scheduledTs.toDate())
        : '-';

    final wasteItems = (data['waste_items'] as List<dynamic>? ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: ResikaPageHeader(
                title: 'Penjemputan',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(height: 12),

            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    if (isCancelled)
                      _buildCancelledIllustration()
                    else if (isWaiting)
                      _buildWaitingIllustration()
                    else
                      _buildMap(vehicleType),

                    const SizedBox(height: 4),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isCancelled)
                            _buildDriverCard(
                              'Penjemputan Dibatalkan',
                              'Pesanan ini tidak dilanjutkan',
                            )
                          else if (isWaiting)
                            _buildDriverCard(
                              'Petugas TPS',
                              'Dijadwalkan: $scheduledDateStr',
                            )
                          else
                            _buildDriverCard(operatorName, vehicleType),

                          const SizedBox(height: 12),

                          _buildLocationCard(address),

                          const SizedBox(height: 12),

                          _buildPaymentMethodCard(paymentMethod, priceEstimate),

                          const SizedBox(height: 12),

                          _buildWasteItemsCard(wasteItems),

                          const SizedBox(height: 12),

                          _buildPaymentSummaryCard(priceEstimate),

                          const SizedBox(height: 12),

                          _buildRewardCard(wasteItems),

                          const SizedBox(height: 12),

                          _buildOrderCodeCard(shortId, data),

                          const SizedBox(height: 12),

                          _buildHelpCard(),

                          const SizedBox(height: 24),

                          if (status == 'scheduled') _buildCancelButton(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMap(String vehicleType) {
    final defaultCenter = LatLng(-6.2088, 106.8456);

    IconData vehicleIcon;
    switch (vehicleType) {
      case 'mobil_pick_up':
      case 'Mobil Pick Up':
        vehicleIcon = Icons.local_shipping;
        break;
      case 'truk_kontainer':
      case 'Truk Kontainer':
        vehicleIcon = Icons.fire_truck;
        break;
      case 'motor_roda_tiga':
      case 'Motor Roda Tiga':
      default:
        vehicleIcon = Icons.two_wheeler;
        break;
    }

    return SizedBox(
      height: 260,
      width: double.infinity,
      child: Stack(
        children: [
          ClipRect(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _vehiclePosition ?? defaultCenter,
                initialZoom: 14.0,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.resika.app',
                ),
                if (_vehiclePosition != null &&
                    _origin != null &&
                    _destination != null)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: [
                          _vehiclePosition!,
                          _isReturning ? _origin! : _destination!,
                        ],
                        color: _kBlue.withValues(alpha: 0.7),
                        strokeWidth: 4,
                        strokeCap: StrokeCap.round,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    if (_vehiclePosition != null)
                      Marker(
                        point: _vehiclePosition!,
                        width: 48,
                        height: 48,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: _kBlue,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            vehicleIcon,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    if (_destination != null)
                      Marker(
                        point: _destination!,
                        width: 44,
                        height: 44,
                        child: const Icon(
                          Icons.location_on,
                          color: _kBlue,
                          size: 44,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  6,
                  _isInitializing ? 16 : 6,
                  6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _isInitializing ? 'Menyiapkan simulasi...' : _statusText,
                      style: const TextStyle(
                        color: Color(0xFF1A1A1A),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (!_isInitializing) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _kBlue,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_etaMinutes == 0 ? '<1' : _etaMinutes} menit',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          if (_isInitializing)
            const Center(
              child: CircularProgressIndicator(color: _kBlue, strokeWidth: 2.5),
            ),
        ],
      ),
    );
  }

  Widget _buildWaitingIllustration() {
    return Container(
      height: 260,
      width: double.infinity,
      color: Colors.white,
      child: Center(
        child: Container(
          width: 130,
          height: 130,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFF0F7FF),
            border: Border.all(color: _kBlue.withValues(alpha: 0.3), width: 3),
          ),
          child: const Center(
            child: Icon(Icons.hourglass_top_rounded, color: _kBlue, size: 58),
          ),
        ),
      ),
    );
  }

  Widget _buildCancelledIllustration() {
    final center = _destination ?? const LatLng(-6.2088, 106.8456);

    return SizedBox(
      height: 260,
      width: double.infinity,
      child: Stack(
        children: [
          ColorFiltered(
            colorFilter: const ColorFilter.matrix(<double>[
              0.2126, 0.7152, 0.0722, 0, 0,
              0.2126, 0.7152, 0.0722, 0, 0,
              0.2126, 0.7152, 0.0722, 0, 0,
              0,      0,      0,      1, 0,
            ]),
            child: ClipRect(
              child: AbsorbPointer(
                absorbing: true,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: 14.5,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.none,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.resika.app',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: center,
                          width: 44,
                          height: 44,
                          child: const Icon(
                            Icons.location_on,
                            color: Color(0xFF9E9E9E),
                            size: 44,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.45),
            ),
          ),

          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: const Color(0xFFE0E0E0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    Icons.do_not_disturb_on_rounded,
                    color: Color(0xFFBDBDBD),
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Penjemputan Dibatalkan',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF9E9E9E),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDriverCard(String userName, String vehicleType) {
    return _buildCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: Color(0xFFE8F4FD),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person, color: _kBlue, size: 26),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    vehicleType,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),

            Row(
              children: [
                _buildIconAction(Icons.phone_outlined, onTap: () {}),
                const SizedBox(width: 8),
                _buildIconAction(Icons.chat_bubble_outline, onTap: () {}),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationCard(String pickupAddress) {
    return _buildCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 20,
                    child: Column(
                      children: [
                        const Icon(
                          Icons.home_outlined,
                          color: _kBlue,
                          size: 20,
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Container(
                            width: 2,
                            color: Colors.grey.shade300,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Alamat Penjemputan',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFFAAAAAA),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            pickupAddress,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(
                  width: 20,
                  child: Icon(Icons.location_on, color: _kBlue, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tujuan Pengantaran',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFFAAAAAA),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _tpsName,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      if (_tpsAddress.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          _tpsAddress,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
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

  Widget _buildPaymentMethodCard(String method, int price) {
    return _buildCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            const Icon(
              Icons.account_balance_wallet_outlined,
              color: _kBlue,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                method,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              _formatRupiah(price),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWasteItemsCard(List<Map<String, dynamic>> items) {
    final bool isSingleItem = items.length == 1;
    return _buildCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Jenis Sampah',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              Text(
                '-',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              )
            else
              ...items.map((item) {
                final catRaw  = (item['category'] as String?) ?? '-';
                final sizeRaw = (item['size'] as String?) ?? '';
                // Tampilkan kategori dan ukuran dalam label Indonesia
                final wasteSize = WasteSize.fromString(sizeRaw);
                final wasteCategory = WasteCategory.fromString(catRaw);
                final categoryLabel = wasteCategory.label; // Bahasa Indonesia: 'Plastik', 'Kertas', dll.
                final sizeLabel = wasteSize.label;         // Bahasa Indonesia: 'Kecil', 'Sedang', 'Besar'
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      if (!isSingleItem) ...[
                        const Icon(Icons.circle, size: 6, color: _kBlue),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        '$categoryLabel ($sizeLabel)',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF3A3A3A),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentSummaryCard(int price) {
    return _buildCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ringkasan Biaya',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 12),
            _buildSummaryRow('Biaya Penanganan', price),
            const Divider(height: 20, color: Color(0xFFEEEEEE)),
            _buildSummaryRow('Total', price, bold: true),
          ],
        ),
      ),
    );
  }

  Widget _buildRewardCard(List<Map<String, dynamic>> items) {
    // Gunakan WasteSize enum sebagai sumber kebenaran tunggal untuk kalkulasi koin
    int totalRewardCoins = 0;
    for (final item in items) {
      final sizeStr = (item['size'] as String?) ?? '';
      totalRewardCoins += WasteSize.fromString(sizeStr).coins;
    }

    return _buildCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _kBlue.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.toll_rounded, color: _kBlue, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Reward ResiCoins',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Koin yang Anda dapatkan dari penjemputan ini',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '+$totalRewardCoins',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _kBlue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCodeCard(String shortId, Map<String, dynamic> data) {
    final ts = data['created_at'] as Timestamp?;
    final createdDate = ts != null ? _formatTimestamp(ts.toDate()) : '-';

    return _buildCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  shortId,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: widget.requestId));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('ID pesanan disalin')),
                    );
                  },
                  child: Icon(
                    Icons.copy_outlined,
                    size: 16,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              createdDate,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHelpCard() {
    return _buildCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Butuh bantuan?',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tim kami siap membantu Anda kapan saja.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            SizedBox(
              child: ElevatedButton.icon(
                onPressed: () {
                },
                icon: const Icon(Icons.headset_mic_outlined, size: 16),
                label: const Text('Buka Pusat Bantuan'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCancelButton() {
    return Center(
      child: TextButton(
        onPressed: () => _confirmCancellation(),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          foregroundColor: const Color(0xFFE57373),
        ),
        child: const Text(
          'Batalkan Penjemputan',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Future<void> _confirmCancellation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Penjemputan?'),
        content: const Text('Apakah Anda yakin ingin membatalkan pesanan ini?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Tidak', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Ya, Batalkan',
              style: TextStyle(
                color: Color(0xFFE57373),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        TrackingSimulator.instance.stop(requestId: widget.requestId);

        await ref.read(pickupActionsProvider.notifier)
            .cancelPickup(widget.requestId);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Penjemputan berhasil dibatalkan.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal membatalkan: $e')),
          );
        }
      }
    }
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8E8E8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildIconAction(IconData icon, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F4FD),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: _kBlue, size: 18),
      ),
    );
  }

  Widget _buildSummaryRow(String label, int amount, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            color: const Color(0xFF3A3A3A),
          ),
        ),
        Text(
          _formatRupiah(amount),
          style: TextStyle(
            fontSize: 13,
            fontWeight: bold ? FontWeight.bold : FontWeight.w500,
            color: const Color(0xFF1A1A1A),
          ),
        ),
      ],
    );
  }

  String _formatRupiah(int price) {
    final s = price.toString();
    final buf = StringBuffer('Rp');
    final offset = s.length % 3;
    for (int i = 0; i < s.length; i++) {
      if (i != 0 && (i - offset) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  String _formatTimestamp(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agt',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
