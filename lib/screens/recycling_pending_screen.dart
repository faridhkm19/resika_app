import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/recycling_reward_service.dart';
import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_page_header.dart';
import 'main_navigation_screen.dart';

// Token warna konsisten dengan Design System
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

/// Halaman menunggu verifikasi laporan daur ulang oleh operator.
/// Menggunakan StreamBuilder real-time ke collection recycling_reports
/// sehingga status otomatis diperbarui saat operator mengubah verification_status
/// via Firebase Console.
///
/// Saat status berubah ke [approved] dan [coin_awarded] masih 0,
/// [RecyclingRewardService.processApproval] dipanggil sekali untuk:
/// - Memberikan ResiCoin ke saldo user
/// - Memperbarui recycling_breakdown di dokumen user
/// - Mencatat transaksi di resicoin_transactions
///
/// Pola identik dengan PickupBookingSuccessScreen:
/// - pending    -> pulsing recycle icon
/// - approved   -> animated checkmark
/// - rejected   -> icon merah
class RecyclingPendingScreen extends StatefulWidget {
  const RecyclingPendingScreen({super.key, required this.reportId});

  final String reportId;

  @override
  State<RecyclingPendingScreen> createState() => _RecyclingPendingScreenState();
}

class _RecyclingPendingScreenState extends State<RecyclingPendingScreen> {
  /// Guard sesi: mencegah pemanggilan [RecyclingRewardService] lebih dari
  /// sekali dalam satu sesi app. Idempotency lintas-sesi dijamin oleh guard
  /// [coin_awarded > 0] di dalam Firestore transaction.
  bool _rewardProcessed = false;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('recycling_reports')
              .doc(widget.reportId)
              .snapshots(),
          builder: (context, snapshot) {
            final data = snapshot.hasData && snapshot.data!.exists
                ? snapshot.data!.data()
                : null;

            final status      = data?['verification_status'] as String? ?? 'pending';
            final coinAwarded = (data?['coin_awarded']       as num?)?.toInt() ?? 0;
            final userId      = data?['user_id']             as String? ?? '';
            final category    = data?['item_category']       as String? ?? '';

            final isPending  = status == 'pending';
            final isApproved = status == 'approved';

            // Picu reward processing satu kali saat status pertama kali berubah ke approved
            // dan coin_awarded masih 0 (belum diproses dari sesi sebelumnya)
            if (isApproved && coinAwarded == 0 && !_rewardProcessed) {
              _rewardProcessed = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                RecyclingRewardService.processApproval(
                  reportId : widget.reportId,
                  userId   : userId,
                  category : category,
                );
              });
            }

            final judulHeader = isPending
                ? 'Menunggu Verifikasi'
                : (isApproved ? 'Laporan Disetujui' : 'Laporan Ditolak');

            return SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                    child: ResikaPageHeader(
                      title        : judulHeader,
                      onBackPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 40),

                          // Icon animasi sesuai status
                          if (isPending)
                            const _PulsingRecycleIcon()
                          else if (isApproved)
                            const _SuccessRecycleIcon()
                          else
                            const _RejectedIcon(),

                          const SizedBox(height: 28),

                          // Judul status
                          Text(
                            isPending
                                ? 'Menunggu Verifikasi Operator...'
                                : (isApproved ? 'Laporan Disetujui! 🎉' : 'Laporan Ditolak'),
                            style: const TextStyle(
                              fontSize  : 22,
                              fontWeight: FontWeight.bold,
                              color     : Color(0xFF1A1A1A),
                            ),
                            textAlign: TextAlign.center,
                          ),

                          const SizedBox(height: 12),

                          // Deskripsi status
                          Text(
                            isPending
                                ? 'Harap tunggu, operator sedang memverifikasi laporan daur ulang kamu.'
                                : (isApproved
                                    ? 'Laporanmu berhasil diverifikasi dan ResiCoin telah dikreditkan!'
                                    : 'Laporan kamu tidak dapat diverifikasi oleh operator. Pastikan foto dan kategori sudah sesuai.'),
                            textAlign: TextAlign.center,
                            style    : const TextStyle(
                              fontSize: 14,
                              color   : Color(0xFF888888),
                              height  : 1.6,
                            ),
                          ),

                          // Banner info (hanya saat pending)
                          if (isPending) ...[
                            const SizedBox(height: 24),
                            _buildInfoBanner(),
                          ],

                          // Banner reward (hanya saat approved)
                          if (isApproved) ...[
                            const SizedBox(height: 24),
                            _buildApprovedBanner(coinAwarded),
                          ],

                          const SizedBox(height: 20),
                          _buildReportIdCard(),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),

                  // Tombol bawah
                  _buildTombolBawah(context, isPending, isApproved),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      width  : double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color       : _kBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border      : Border.all(color: _kBlue.withValues(alpha: 0.3)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: _kBlue, size: 18),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Kamu bisa menutup halaman ini dan memantau status laporan lewat menu Aktivitas.',
              style: TextStyle(fontSize: 13, color: Color(0xFF1E567C), height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  /// Banner reward saat approved.
  /// Jika [coinAwarded] > 0 tampilkan jumlah coin yang diterima.
  /// Jika masih 0 (processing in-flight), tampilkan pesan sedang diproses.
  Widget _buildApprovedBanner(int coinAwarded) {
    final hasCoins = coinAwarded > 0;
    return Container(
      width  : double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color       : _kGreen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border      : Border.all(color: _kGreen.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.eco_rounded, color: _kGreen, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: hasCoins
                ? Text(
                    '+$coinAwarded ResiCoin berhasil ditambahkan ke saldo kamu sebagai reward daur ulang! 🎉',
                    style: const TextStyle(
                      fontSize  : 13,
                      color     : Color(0xFF2E6B3E),
                      height    : 1.5,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : const Text(
                    'ResiCoin sedang diproses dan akan segera ditambahkan ke saldo kamu...',
                    style: TextStyle(fontSize: 13, color: Color(0xFF2E6B3E), height: 1.5),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportIdCard() {
    final shortId = widget.reportId.length > 12
        ? widget.reportId.substring(0, 12)
        : widget.reportId;
    return Container(
      width  : double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color       : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
        border      : Border.all(color: const Color(0xFFE8E8E8)),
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
                  'ID Laporan',
                  style: TextStyle(fontSize: 11, color: Color(0xFFAAAAAA), fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  '$shortId...',
                  style: const TextStyle(
                    fontSize    : 13,
                    color       : Color(0xFF555555),
                    fontWeight  : FontWeight.w600,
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

  Widget _buildTombolBawah(BuildContext context, bool isPending, bool isApproved) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        children: [
          if (!isPending) ...[
            GradientContinueButton(
              label    : 'Laporkan Daur Ulang Lagi',
              isEnabled: true,
              onPressed: () {
                // Kembali ke RecyclingScreen (pop 2 halaman: pending + report)
                Navigator.of(context).popUntil(
                  (route) => route.settings.name == '/' || route.isFirst,
                );
              },
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
                  (route) => false,
                );
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side   : const BorderSide(color: _kBlue, width: 1.5),
                shape  : RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text(
                'Kembali ke Beranda',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kBlue),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Widget Animasi ─────────────────────────────────────────────────────────────

/// Animasi pulsing saat menunggu verifikasi operator
class _PulsingRecycleIcon extends StatefulWidget {
  const _PulsingRecycleIcon();

  @override
  State<_PulsingRecycleIcon> createState() => _PulsingRecycleIconState();
}

class _PulsingRecycleIconState extends State<_PulsingRecycleIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double>   _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.92, end: 1.08)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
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
        width : 88, height: 88,
        decoration: BoxDecoration(
          shape : BoxShape.circle,
          color : _kBlue.withValues(alpha: 0.12),
          border: Border.all(color: _kBlue.withValues(alpha: 0.5), width: 2),
        ),
        child: const Center(
          child: Icon(Icons.recycling_rounded, size: 44, color: _kBlue),
        ),
      ),
    );
  }
}

/// Animasi pop saat laporan disetujui
class _SuccessRecycleIcon extends StatefulWidget {
  const _SuccessRecycleIcon();

  @override
  State<_SuccessRecycleIcon> createState() => _SuccessRecycleIconState();
}

class _SuccessRecycleIconState extends State<_SuccessRecycleIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double>   _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500))
      ..forward();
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
        width : 88, height: 88,
        decoration: BoxDecoration(
          shape   : BoxShape.circle,
          gradient: const LinearGradient(
            colors: [_kBlue, _kGreen],
            begin : Alignment.topLeft,
            end   : Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color     : _kBlue.withValues(alpha: 0.35),
              blurRadius: 16,
              offset    : const Offset(0, 6),
            ),
          ],
        ),
        child: const Center(
          child: Icon(Icons.check_rounded, size: 48, color: Colors.white),
        ),
      ),
    );
  }
}

/// Icon statis untuk laporan yang ditolak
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
