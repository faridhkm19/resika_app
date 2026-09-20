import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_page_header.dart';
import 'main_navigation_screen.dart';

// Warna dasar antarmuka
const Color _kBlue    = Color(0xFF5DA1D2);

// Halaman status konfirmasi pesanan
class PickupBookingSuccessScreen extends StatelessWidget {
  const PickupBookingSuccessScreen({
    super.key,
    required this.bookingId,
  });

  final String bookingId;

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('pickup_requests')
        .doc(bookingId)
        .snapshots();

    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: stream,
          builder: (context, snapshot) {
            final data = snapshot.hasData && snapshot.data!.exists ? snapshot.data!.data() : null;
            final String status = data?['status'] as String? ?? 'pending_acceptance';
            final String? cancelReason = data?['cancellation_reason'] as String?;

            final bool isPending = status == 'pending_acceptance';
            final bool isCancelled = status == 'cancelled';

            return SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                    child: ResikaPageHeader(
                      title: 'Penjemputan',
                      onBackPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 32),
                          isPending
                              ? _PulsingIcon()
                              : (isCancelled ? const _RejectedIcon() : _SuccessIcon()),
                          const SizedBox(height: 28),
                          Text(
                            isPending
                                ? 'Menunggu Operator...'
                                : (isCancelled ? 'Request Ditolak' : 'Request Diterima!'),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1A1A),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          if (isPending) _buildInfoBanner(),
                          if (isCancelled && cancelReason != null && cancelReason.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _buildCancelReasonBanner(cancelReason),
                          ],
                          const SizedBox(height: 20),
                          _buildBookingIdCard(),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                  _buildButtons(context, isPending, isCancelled),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCancelReasonBanner(String reason) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE57373).withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: Color(0xFFE57373), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Alasan penolakan: $reason',
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFFC62828),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBlue.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: _kBlue, size: 18),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Anda bisa keluar dan memantau status pesanan ini lewat menu Activity.',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF1E567C),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingIdCard() {
    final shortId = bookingId.length > 12 ? bookingId.substring(0, 12) : bookingId;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8E8E8)),
      ),
      child: Row(
        children: [
          const Icon(Icons.receipt_long_outlined, size: 18, color: _kBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Booking ID',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFFAAAAAA),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$shortId...',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF555555),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButtons(BuildContext context, bool isPending, bool isCancelled) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        children: [
          // Tombol lihat aktivitas
          if (!isPending && !isCancelled) ...[
            GradientContinueButton(
              label: 'Lihat di Activity',
              isEnabled: true,
              onPressed: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const MainNavigationScreen(initialIndex: 1),
                  ),
                  (route) => false,
                );
              },
            ),
            const SizedBox(height: 12),
          ],

          // Tombol kembali ke beranda
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const MainNavigationScreen(),
                  ),
                  (route) => false,
                );
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: _kBlue, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Kembali ke Beranda',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _kBlue,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Animasi indikator menunggu
class _PulsingIcon extends StatefulWidget {
  @override
  State<_PulsingIcon> createState() => _PulsingIconState();
}

class _PulsingIconState extends State<_PulsingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _kBlue.withValues(alpha: 0.12),
          border: Border.all(
            color: _kBlue.withValues(alpha: 0.5),
            width: 2,
          ),
        ),
        child: const Center(
          child: Icon(
            Icons.hourglass_top_rounded,
            size: 44,
            color: _kBlue,
          ),
        ),
      ),
    );
  }
}

// Icon status request ditolak
class _RejectedIcon extends StatelessWidget {
  const _RejectedIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width : 88, height: 88,
      decoration: BoxDecoration(
        shape : BoxShape.circle,
        color : const Color(0xFFFFEBEE),
        border: Border.all(color: const Color(0xFFE57373).withValues(alpha: 0.5), width: 2),
      ),
      child: const Center(
        child: Icon(Icons.cancel_outlined, size: 44, color: Color(0xFFE57373)),
      ),
    );
  }
}

// Animasi pemesanan berhasil
class _SuccessIcon extends StatefulWidget {
  @override
  State<_SuccessIcon> createState() => _SuccessIconState();
}

class _SuccessIconState extends State<_SuccessIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _kBlue.withValues(alpha: 0.12),
        ),
        child: const Center(
          child: Icon(
            Icons.check_rounded,
            size: 48,
            color: _kBlue,
          ),
        ),
      ),
    );
  }
}
