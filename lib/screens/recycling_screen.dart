import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../widgets/resika_page_header.dart';
import 'recycling_report_screen.dart';
import '../services/recycling_reward_service.dart';

// ── Token warna konsisten dengan Design System ─────────────────────────────
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Target minimum barang daur ulang untuk mencapai Level 5
const int _kLevel5Target = 21;

// ── Helper functions ─────────────────────────────────────────────────────────

/// Menghitung level berdasarkan total barang didaur ulang.
/// Level 1 = default (sejak belum ada barang pun, agar tampilan lebih ramah).
int _getLevel(int total) {
  if (total >= 21) return 5;
  if (total >= 16) return 4;
  if (total >= 11) return 3;
  if (total >= 6)  return 2;
  return 1;
}

/// Total item kumulatif minimum untuk MULAI level ini (batas bawah).
/// Level 1 = 0, Level 2 = 5, Level 3 = 10, Level 4 = 15, Level 5 = 20.
int _getLevelStart(int level) {
  switch (level) {
    case 2:  return 5;
    case 3:  return 10;
    case 4:  return 15;
    case 5:  return 20;
    default: return 0;
  }
}

/// Target kumulatif untuk menyelesaikan level saat ini.
/// Level 1 → 5, Level 2 → 10, Level 3 → 15, Level 4 → 20, Level 5 → sudah max.
int _getLevelTarget(int level) {
  switch (level) {
    case 1:  return 5;
    case 2:  return 10;
    case 3:  return 15;
    case 4:  return 20;
    default: return _kLevel5Target; // Level 5 = sudah max
  }
}

/// Progress arc RELATIF terhadap rentang level saat ini (0.0–1.0).
///
/// Arc selalu dimulai dari 0.0 saat user pertama kali masuk level baru,
/// dan mencapai 1.0 ketika level selesai (siap naik level berikutnya).
///
/// Contoh:
///   total=0  → Level 1 → (0-0)/5  = 0.0  ✅ arc kosong
///   total=3  → Level 1 → (3-0)/5  = 0.6
///   total=5  → Level 1 → (5-0)/5  = 1.0  ✅ arc penuh, naik level
///   total=6  → Level 2 → (6-5)/5  = 0.2  ✅ arc reset, mulai dari awal
///   total=10 → Level 2 → (10-5)/5 = 1.0  ✅ arc penuh lagi
///   total=11 → Level 3 → (11-10)/5= 0.2  ✅ reset lagi
double _getLevelProgress(int total, int level) {
  if (level >= 5) return 1.0;
  const int itemsPerLevel = 5; // setiap level memerlukan 5 item
  final int start = _getLevelStart(level);
  return ((total - start) / itemsPerLevel).clamp(0.0, 1.0);
}

/// Emoji visual tanaman bertahap sesuai level.
String _getPlantEmoji(int level) {
  switch (level) {
    case 5:  return '🌳';
    case 4:  return '🌲';
    case 3:  return '🪴';
    case 2:  return '🌿';
    default: return '🌱';
  }
}

/// Keterangan tahap pertumbuhan tanaman per level.
String _getPlantStage(int level) {
  switch (level) {
    case 5:  return 'Pohon Penuh';
    case 4:  return 'Tanaman Dewasa';
    case 3:  return 'Tanaman Muda';
    case 2:  return 'Tunas Muncul';
    default: return 'Biji Ditanam';
  }
}

/// Pemetaan kunci breakdown Firestore ke info tampilan.
/// key    : kunci lowercase di field recycling_breakdown Firestore
/// keyAlt : ID kategori (capitalized) yang digunakan sebagai fallback
const List<Map<String, dynamic>> _kBreakdownCategories = [
  {'key': 'plastic',    'keyAlt': 'Plastic',    'label': 'Plastik',    'icon': Icons.local_drink},
  {'key': 'paper',      'keyAlt': 'Paper',       'label': 'Kertas',     'icon': Icons.description},
  {'key': 'cardboard',  'keyAlt': 'Cardboard',   'label': 'Kardus',     'icon': Icons.inventory_2},
  {'key': 'glass',      'keyAlt': 'Glass',       'label': 'Kaca',       'icon': Icons.wine_bar},
  {'key': 'metal',      'keyAlt': 'Metal',       'label': 'Logam',      'icon': Icons.hardware},
  {'key': 'electronic', 'keyAlt': 'Electronic',  'label': 'Elektronik', 'icon': Icons.electrical_services},
  {'key': 'textile',    'keyAlt': 'Textile',     'label': 'Tekstil',    'icon': Icons.checkroom},
];

// ── RecyclingScreen ──────────────────────────────────────────────────────────

/// Dashboard utama Daur Ulang.
/// Menampilkan indikator level gamifikasi (visual tanaman + arc progress),
/// statistik breakdown per kategori, dan riwayat laporan.
/// Navigasi internal via bottom bar: Statistik Saya ↔ Riwayat.
/// FAB kamera di tengah bottom bar membuka RecyclingReportScreen.
class RecyclingScreen extends StatefulWidget {
  const RecyclingScreen({super.key});

  @override
  State<RecyclingScreen> createState() => _RecyclingScreenState();
}

class _RecyclingScreenState extends State<RecyclingScreen> {
  int _currentTabIndex = 0;
  bool _isCameraLoading = false;

  // Radius notch: sedikit lebih besar dari setengah FAB (30px) + margin 6px
  static const double _kNotchR = 36.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                  child: ResikaPageHeader(
                    title        : 'Daur Ulang',
                    onBackPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index   : _currentTabIndex,
                    children: const [_MyStatsTab(), _HistoryTab()],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 0, left: 0, right: 0,
            child : _buildBottomNavBar(),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavBar() {
    final safeBottom = MediaQuery.of(context).padding.bottom;
    return Stack(
      clipBehavior: Clip.none,
      alignment   : Alignment.topCenter,
      children    : [
        // ── Gradient bar dengan notch semicircle dipotong via ClipPath ──────
        // Path.combine(difference) memotong lingkaran dari persegi panjang bar
        // secara tepat dan smooth tanpa artefak rendering.
        ClipPath(
          clipper: _SemicircleNotchClipper(_kNotchR),
          child  : Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_kGreen, _kBlue],
                begin : Alignment.centerLeft,
                end   : Alignment.centerRight,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 64,
                  child : Row(
                    children: [
                      _buildTabItem(0, Icons.insert_chart_outlined_rounded, 'Statistik'),
                      // Ruang untuk notch — lebarnya = diameter notch + margin
                      SizedBox(width: _kNotchR * 2 + 8),
                      _buildTabItem(1, Icons.history_rounded, 'Riwayat'),
                    ],
                  ),
                ),
                SizedBox(height: safeBottom),
              ],
            ),
          ),
        ),
        // ── FAB kamera, posisi center tepat di tengah notch ─────────────────
        Positioned(
          top  : -30.0,
          child: GestureDetector(
            onTap: _openCamera,
            child: Container(
              width : 60, height: 60,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_kGreen, _kBlue],
                  begin : Alignment.centerLeft,
                  end   : Alignment.centerRight,
                ),
                shape: BoxShape.circle,
              ),
              child: _isCameraLoading
                  ? const SizedBox(
                      width: 24, height: 24,
                      child: CircularProgressIndicator(
                        color      : Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Icon(Icons.add_a_photo_outlined, color: Colors.white, size: 26),
            ),
          ),
        ),
      ],   // end Stack children
    );
  }

  // Buka kamera langsung saat FAB diklik.
  // Setelah foto berhasil diambil, push ke RecyclingReportScreen dengan foto tersebut.
  Future<void> _openCamera() async {
    if (_isCameraLoading) return;
    setState(() => _isCameraLoading = true);
    try {
      final XFile? file = await ImagePicker().pickImage(
        source      : ImageSource.camera,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => RecyclingReportScreen(initialPhoto: file),
        ),
      );
    } finally {
      if (mounted) setState(() => _isCameraLoading = false);
    }
  }

  Widget _buildTabItem(int index, IconData icon, String label) {
    final isActive = _currentTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap    : () => setState(() => _currentTabIndex = index),
        behavior : HitTestBehavior.opaque,
        child    : Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: isActive ? Colors.white : Colors.white54),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize  : 10,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color     : isActive ? Colors.white : Colors.white54,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// Memotong semicircle dari tepi atas-tengah widget.
/// Menggunakan Path.combine(difference) untuk mengurangi area lingkaran
/// dari persegi panjang penuh — menghasilkan notch yang bersih dan smooth.
class _SemicircleNotchClipper extends CustomClipper<Path> {
  const _SemicircleNotchClipper(this.notchRadius);
  final double notchRadius;

  @override
  Path getClip(Size size) {
    final cx = size.width / 2;
    // Persegi panjang penuh bar
    final barRect = Path()..addRect(Offset.zero & size);
    // Lingkaran penuh berpusat di tepi atas tengah.
    // Hanya setengah bawahnya yang overlap dengan bar → menciptakan notch semicircle.
    final circle = Path()
      ..addOval(Rect.fromCircle(
        center: Offset(cx, 0),
        radius: notchRadius,
      ));
    // Kurangkan area lingkaran dari persegi → notch bersih
    return Path.combine(PathOperation.difference, barRect, circle);
  }

  @override
  bool shouldReclip(_SemicircleNotchClipper old) => old.notchRadius != notchRadius;
}

// ── _MyStatsTab ──────────────────────────────────────────────────────────────

/// Tab utama: menampilkan kartu level tanaman dan breakdown kategori daur ulang.
/// Data diambil dari field recycling_breakdown di collection users via StreamBuilder.
class _MyStatsTab extends StatelessWidget {
  const _MyStatsTab();

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Center(
        child: Text('Pengguna tidak ditemukan.', style: TextStyle(color: Color(0xFF888888))),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream : FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(strokeWidth: 2.5, color: _kBlue),
          );
        }

        final data      = snapshot.data?.data() as Map<String, dynamic>?;
        final breakdown = (data?['recycling_breakdown'] as Map<String, dynamic>?) ?? {};
        // Jumlahkan semua nilai dalam breakdown map
        final total     = breakdown.values.fold<int>(
          0, (sum, v) => sum + ((v as num?)?.toInt() ?? 0),
        );
        final level = _getLevel(total);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          child  : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Indikator level tanaman dengan arc progress
              _LevelCard(total: total, level: level),
              const SizedBox(height: 28),

              const Text(
                'Barang Didaur Ulang',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
              ),
              const SizedBox(height: 12),

              if (total == 0)
                const _EmptyBreakdownWidget()
              else
                ..._buildBreakdownCards(breakdown),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildBreakdownCards(Map<String, dynamic> breakdown) {
    final result = <Widget>[];
    for (final cat in _kBreakdownCategories) {
      final key    = cat['key']    as String;
      final keyAlt = cat['keyAlt'] as String;
      // Coba kunci lowercase terlebih dahulu, lalu fallback ke ID capitalized
      final count  = ((breakdown[key] ?? breakdown[keyAlt] ?? 0) as num).toInt();
      if (count > 0) {
        result.add(_BreakdownCard(
          icon : cat['icon']  as IconData,
          label: cat['label'] as String,
          count: count,
        ));
        result.add(const SizedBox(height: 10));
      }
    }
    return result;
  }
}

// ── _LevelCard ───────────────────────────────────────────────────────────────

/// Kartu indikator level yang menampilkan:
/// - Circular arc progress (speedometer style, 270°)
/// - Visual emoji tanaman bertahap sesuai level
/// - Banner gradient di bawah dengan info progres kumulatif
class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.total, required this.level});

  final int total;
  final int level;

  @override
  Widget build(BuildContext context) {
    // Progress arc: relatif terhadap target level saat ini
    final progress   = _getLevelProgress(total, level);
    final isMaxLevel = level >= 5;
    // Teks banner: "total/targetLevel Daur Ulang Diperlukan"
    // Contoh: Level 1 → "0/5", Level 2 → "6/10", Level 5 → pesan max
    final levelTarget = _getLevelTarget(level);
    final bannerText  = isMaxLevel
        ? '$total Item Didaur Ulang · Level Maksimal 🎉'
        : '$total/$levelTarget Daur Ulang Diperlukan';

    return Container(
      decoration : BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow   : [
          BoxShadow(
            color     : Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset    : const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        children: [
          // ── Area arc + visual tanaman ───────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
            child  : Center(
              child: SizedBox(
                width : 200, height: 200,
                child : Stack(
                  alignment: Alignment.center,
                  children  : [
                    // Arc progress indicator
                    CustomPaint(
                      size   : const Size(200, 200),
                      painter: _ArcPainter(progress: progress),
                    ),
                    // Konten tanaman di tengah arc
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _getPlantEmoji(level),
                          style: const TextStyle(fontSize: 64, height: 1.1),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Level $level',
                          style: const TextStyle(
                            fontSize  : 18,
                            fontWeight: FontWeight.bold,
                            color     : Color(0xFF1A1A1A),
                          ),
                        ),
                        Text(
                          _getPlantStage(level),
                          style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          // ── Banner progres di bawah kartu ──────────────────────────────
          Container(
            width      : double.infinity,
            padding    : const EdgeInsets.symmetric(vertical: 14),
            decoration : const BoxDecoration(
              gradient: LinearGradient(
                colors: [_kBlue, _kGreen],
                begin : Alignment.centerLeft,
                end   : Alignment.centerRight,
              ),
            ),
            child: Text(
              bannerText,
              textAlign: TextAlign.center,
              style    : const TextStyle(
                fontSize  : 13,
                fontWeight: FontWeight.w600,
                color     : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── _ArcPainter ──────────────────────────────────────────────────────────────

/// CustomPainter untuk arc progress indicator gaya speedometer.
/// Busur dimulai dari sudut 135° (kiri-bawah) melingkar 270° searah jarum jam
/// sehingga ujung busur berada di sudut 405° (kanan-bawah) membentuk gap di bawah.
class _ArcPainter extends CustomPainter {
  const _ArcPainter({required this.progress});

  final double progress;

  static const double _startAngle = 135.0 * pi / 180.0; // 135°
  static const double _sweepTotal = 270.0 * pi / 180.0; // 270°
  static const double _strokeW    = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    final center  = Offset(size.width / 2, size.height / 2);
    final radius  = size.width / 2 - 18;
    final arcRect = Rect.fromCircle(center: center, radius: radius);

    // Latar track abu-abu hijau muda
    canvas.drawArc(
      arcRect, _startAngle, _sweepTotal, false,
      Paint()
        ..color      = const Color(0xFFD6EFD8)
        ..style      = PaintingStyle.stroke
        ..strokeWidth= _strokeW
        ..strokeCap  = StrokeCap.round,
    );

    // Progress arc dengan gradient biru → hijau
    if (progress > 0.0) {
      canvas.drawArc(
        arcRect, _startAngle, _sweepTotal * progress, false,
        Paint()
          ..shader     = const LinearGradient(
              colors: [_kBlue, _kGreen],
              begin : Alignment.topLeft,
              end   : Alignment.bottomRight,
            ).createShader(arcRect)
          ..style      = PaintingStyle.stroke
          ..strokeWidth= _strokeW
          ..strokeCap  = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.progress != progress;
}

// ── _BreakdownCard ────────────────────────────────────────────────────────────

/// Kartu satu baris menampilkan ikon kategori, nama kategori, dan jumlah kali.
class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({
    required this.icon,
    required this.label,
    required this.count,
  });

  final IconData icon;
  final String   label;
  final int      count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding   : const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border      : Border.all(color: const Color(0xFFF0F0F0)),
        boxShadow   : [
          BoxShadow(
            color     : Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset    : const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Ikon dalam kotak biru muda
          Container(
            width : 44, height: 44,
            decoration: BoxDecoration(
              color       : const Color(0xFFEBF4FB),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 22, color: _kBlue),
          ),
          const SizedBox(width: 14),
          // Nama kategori
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize  : 14,
                fontWeight: FontWeight.w500,
                color     : Color(0xFF1A1A1A),
              ),
            ),
          ),
          // Jumlah
          Text(
            '$count Kali',
            style: const TextStyle(
              fontSize  : 13,
              fontWeight: FontWeight.w600,
              color     : Color(0xFF1A1A1A),
            ),
          ),
        ],
      ),
    );
  }
}

// ── _EmptyBreakdownWidget ─────────────────────────────────────────────────────

class _EmptyBreakdownWidget extends StatelessWidget {
  const _EmptyBreakdownWidget();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Tanpa ikon — hanya teks saja sesuai permintaan
            const Text(
              'Belum ada barang didaur ulang',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF3A3A3A)),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tekan tombol kamera di bawah untuk\nmelaporkan kegiatan daur ulang pertamamu.',
              textAlign: TextAlign.center,
              style    : TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF888888)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── _HistoryTab ───────────────────────────────────────────────────────────────

/// Tab riwayat: menampilkan semua laporan daur ulang milik user saat ini
/// dari collection recycling_reports, diurutkan berdasarkan submitted_at descending.
/// Pengurutan dilakukan di sisi client untuk menghindari kebutuhan composite index.
///
/// Fallback reward processing: jika laporan sudah approved namun coin_awarded
/// masih 0 (misal user menutup app sebelum melihat RecyclingPendingScreen),
/// [RecyclingRewardService.processApproval] dipanggil sebagai cadangan.
class _HistoryTab extends StatefulWidget {
  const _HistoryTab();

  @override
  State<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<_HistoryTab> {
  /// Set ID laporan yang sudah dipicu reward-nya di sesi ini.
  /// Mencegah pemanggilan ganda [RecyclingRewardService] untuk laporan yang sama.
  final Set<String> _triggeredIds = {};

  String _statusLabel(String status) {
    switch (status) {
      case 'approved': return 'Disetujui';
      case 'rejected': return 'Ditolak';
      default:         return 'Menunggu';
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'approved': return const Color(0xFF66B054);
      case 'rejected': return const Color(0xFFE57373);
      default:         return const Color(0xFFF9A825); // amber/kuning untuk pending
    }
  }

  String _categoryLabel(String id) {
    const map = {
      'Plastic'   : 'Plastik',
      'Paper'     : 'Kertas',
      'Cardboard' : 'Kardus',
      'Glass'     : 'Kaca',
      'Metal'     : 'Logam',
      'Electronic': 'Elektronik',
      'Textile'   : 'Tekstil',
    };
    return map[id] ?? id;
  }

  IconData _categoryIcon(String id) {
    const map = {
      'Plastic'   : Icons.local_drink,
      'Paper'     : Icons.description,
      'Cardboard' : Icons.inventory_2,
      'Glass'     : Icons.wine_bar,
      'Metal'     : Icons.hardware,
      'Electronic': Icons.electrical_services,
      'Textile'   : Icons.checkroom,
    };
    return map[id] ?? Icons.recycling;
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Center(child: Text('Pengguna tidak ditemukan.'));
    }

    return StreamBuilder<QuerySnapshot>(
      stream : FirebaseFirestore.instance
          .collection('recycling_reports')
          .where('user_id', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(strokeWidth: 2.5, color: _kBlue),
          );
        }

        // Salin daftar agar bisa diurutkan
        final docs = List.of(snapshot.data?.docs ?? []);

        // Urutkan submitted_at descending di memory — menghindari composite index
        docs.sort((a, b) {
          final aTime = (a.data() as Map<String, dynamic>)['submitted_at'] as Timestamp?;
          final bTime = (b.data() as Map<String, dynamic>)['submitted_at'] as Timestamp?;
          if (aTime == null && bTime == null) return 0;
          if (aTime == null) return 1;
          if (bTime == null) return -1;
          return bTime.compareTo(aTime);
        });

        // Fallback: proses reward untuk laporan approved yang belum diproses
        // (kasus user menutup app sebelum melihat RecyclingPendingScreen)
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          for (final doc in docs) {
            final d          = doc.data() as Map<String, dynamic>;
            final status     = d['verification_status'] as String? ?? 'pending';
            final coinAward  = (d['coin_awarded']       as num?)?.toInt() ?? 0;
            if (status == 'approved' && coinAward == 0 && !_triggeredIds.contains(doc.id)) {
              _triggeredIds.add(doc.id);
              RecyclingRewardService.processApproval(
                reportId : doc.id,
                userId   : d['user_id']       as String? ?? '',
                category : d['item_category'] as String? ?? '',
              );
            }
          }
        });

        if (docs.isEmpty) return const _EmptyHistoryWidget();

        return ListView.separated(
          padding         : const EdgeInsets.fromLTRB(20, 16, 20, 120),
          itemCount       : docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder     : (context, index) {
            final data        = docs[index].data() as Map<String, dynamic>;
            final category    = data['item_category']       as String? ?? '';
            final status      = data['verification_status'] as String? ?? 'pending';
            final photoUrl    = data['photo_url']           as String?;
            final ts          = data['submitted_at']        as Timestamp?;
            final dateStr     = ts != null ? _formatDate(ts.toDate()) : '—';
            final coinAwarded = (data['coin_awarded']       as num?)?.toInt() ?? 0;

            return _HistoryCard(
              categoryLabel: _categoryLabel(category),
              categoryIcon : _categoryIcon(category),
              statusLabel  : _statusLabel(status),
              statusColor  : _statusColor(status),
              photoUrl     : photoUrl,
              dateStr      : dateStr,
              coinAwarded  : coinAwarded,
            );
          },
        );
      },
    );
  }
}

// ── _HistoryCard ──────────────────────────────────────────────────────────────

/// Kartu satu baris riwayat laporan daur ulang.
/// Menampilkan thumbnail foto, kategori, tanggal, badge status, dan
/// (jika approved dan [coinAwarded] > 0) keterangan ResiCoin yang diperoleh.
class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.categoryLabel,
    required this.categoryIcon,
    required this.statusLabel,
    required this.statusColor,
    this.photoUrl,
    required this.dateStr,
    this.coinAwarded = 0,
  });

  final String   categoryLabel;
  final IconData categoryIcon;
  final String   statusLabel;
  final Color    statusColor;
  final String?  photoUrl;
  final String   dateStr;
  /// Jumlah ResiCoin yang diberikan. 0 berarti belum diproses atau ditolak.
  final int      coinAwarded;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border      : Border.all(color: const Color(0xFFF0F0F0)),
        boxShadow   : [
          BoxShadow(
            color     : Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset    : const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Thumbnail foto atau placeholder
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(14)),
            child: photoUrl != null && photoUrl!.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl    : photoUrl!,
                    width       : 80,
                    height      : 80,
                    fit         : BoxFit.cover,
                    // Batasi resolusi decode di memori GPU agar tidak OOM
                    memCacheWidth : 160,
                    memCacheHeight: 160,
                    fadeInDuration: const Duration(milliseconds: 200),
                    placeholder: (context, url) => _buildShimmer(),
                    errorWidget: (context, url, error) => _buildPlaceholder(),
                  )
                : _buildPlaceholder(),
          ),
          // Info kategori, tanggal, dan coin
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    categoryLabel,
                    style: const TextStyle(
                      fontSize  : 14,
                      fontWeight: FontWeight.w600,
                      color     : Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dateStr,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
                  ),
                  // Keterangan ResiCoin: hanya tampil saat approved dan sudah diproses
                  if (coinAwarded > 0) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.toll_rounded, size: 12, color: _kGreen),
                        const SizedBox(width: 3),
                        Text(
                          '$coinAwarded ResiCoin',
                          style: const TextStyle(
                            fontSize  : 11,
                            fontWeight: FontWeight.w600,
                            color     : _kGreen,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Badge status verifikasi
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Container(
              padding   : const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color       : statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                  fontSize  : 11,
                  fontWeight: FontWeight.w600,
                  color     : statusColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width : 80, height: 80,
      color : const Color(0xFFEBF4FB),
      child : Icon(categoryIcon, size: 32, color: _kBlue),
    );
  }

  // Shimmer loading placeholder — animasi pulse berulang agar tidak terlihat hitam
  Widget _buildShimmer() => const _ShimmerBox(width: 80, height: 80);
}

// ── _ShimmerBox — placeholder animasi berulang untuk gambar yang sedang dimuat ──
class _ShimmerBox extends StatefulWidget {
  const _ShimmerBox({required this.width, required this.height});
  final double width;
  final double height;

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Color?>    _color;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync  : this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _color = ColorTween(
      begin: const Color(0xFFCCE4F5),
      end  : const Color(0xFFEBF4FB),
    ).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _color,
      builder  : (_, __) => Container(
        width : widget.width,
        height: widget.height,
        color : _color.value ?? const Color(0xFFDDEEF8),
      ),
    );
  }
}

// ── _EmptyHistoryWidget ───────────────────────────────────────────────────────

class _EmptyHistoryWidget extends StatelessWidget {
  const _EmptyHistoryWidget();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding   : const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color       : const Color(0xFFEBF4FB),
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(Icons.history, size: 32, color: _kBlue),
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum ada riwayat laporan',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF3A3A3A)),
            ),
            const SizedBox(height: 6),
            const Text(
              'Laporan daur ulang yang sudah kamu kirim\nakan muncul di sini.',
              textAlign: TextAlign.center,
              style    : TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF888888)),
            ),
          ],
        ),
      ),
    );
  }
}
