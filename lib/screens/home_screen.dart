import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'green_tips_list_screen.dart';
import 'pickup_address_map_screen.dart';
import 'pickup_waste_screen.dart';
import 'recycling_screen.dart';
import 'resi_coin_screen.dart';
import 'waste_bank_directory_screen.dart';

// Warna dasar antarmuka
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Halaman utama beranda
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _userData;
  bool _isFetching = true;

  // Langganan data profil pengguna
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;

  static const double _searchBarHeight = 56.0;

  final PageController _bannerController = PageController();
  int _currentBannerPage = 0;

  // Pencarian layanan inline
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _startUserStream();
    _bannerController.addListener(() {
      final page = _bannerController.page?.round() ?? 0;
      if (page != _currentBannerPage) {
        setState(() => _currentBannerPage = page);
      }
    });
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.trim());
    });
  }

  @override
  void dispose() {
    _userSub?.cancel();
    _bannerController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Pantau profil pengguna dari database
  void _startUserStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _isFetching = false);
      return;
    }
    _userSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen(
          (doc) {
            if (mounted) {
              setState(() {
                _userData   = doc.data();
                _isFetching = false;
              });
            }
          },
          onError: (e) {
            debugPrint('HomeScreen: user stream error — $e');
            if (mounted) setState(() => _isFetching = false);
          },
        );
  }

  // Navigasi ke direktori bank sampah
  void _goToWasteBankDirectory() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const WasteBankDirectoryScreen(),
      ),
    );
  }

  // Tampilkan peta pemilihan alamat
  Future<void> _openAddressMapPicker() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => PickupAddressMapScreen(
          initialAddress: (_userData?['home_address'] as String?)?.trim(),
        ),
      ),
    );
    if (result != null && mounted) {
      final newAddress = result['address'] as String?;
      if (newAddress != null && newAddress.isNotEmpty) {
        // Perbarui tampilan alamat lokal
        setState(() {
          _userData ??= {};
          _userData!['home_address'] = newAddress;
        });

        // Simpan alamat ke database
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) {
          try {
            await FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .set({'home_address': newAddress}, SetOptions(merge: true));
          } catch (e) {
            debugPrint('HomeScreen: gagal menyimpan alamat ke Firestore — $e');
          }
        }
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final bool isSearching = _searchQuery.isNotEmpty;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header beranda
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [_kBlue, _kGreen],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 16),
                      _buildAddressRow(),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildSearchBar(),
            ),

            // Sembunyikan banner saat sedang mencari
            if (!isSearching) ...[  
              const SizedBox(height: 16),
              _buildBannerCarousel(),
              const SizedBox(height: 10),
              _buildDotIndicator(),
            ],

            // Menu layanan utama — difilter saat ada query
            const SizedBox(height: 20),
            _buildOurServicesSection(query: _searchQuery),

            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  // Header profil dan notifikasi
  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Foto profil pengguna
        _buildAvatar(),
        const SizedBox(width: 12),

        // Teks sapaan pengguna
        Expanded(child: _buildGreeting()),

        // Ikon notifikasi
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            onPressed: () {
              // TODO: navigasi ke halaman notifikasi
            },
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_outlined,
                  color: Colors.black87,
                  size: 24,
                ),
                Positioned(
                  right: 2,
                  top: 2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE53935),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar() {
    if (_isFetching) {
      return const SizedBox(
        width: 56,
        height: 56,
        child: CircleAvatar(
          backgroundColor: Colors.white24,
          child: SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ),
      );
    }

    final photoUrl = _userData?['profile_photo_url'] as String?;

    return CircleAvatar(
      radius: 28,
      backgroundColor: Colors.white24,
      backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
          ? NetworkImage(photoUrl)
          : null,
      child: (photoUrl == null || photoUrl.isEmpty)
          ? const Icon(Icons.person, color: Colors.white, size: 32)
          : null,
    );
  }

  // Tampilan sapaan pengguna
  Widget _buildGreeting() {
    if (_isFetching) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _skeletonLine(width: 60, height: 12),
          const SizedBox(height: 5),
          _skeletonLine(width: 140, height: 18),
        ],
      );
    }

    final fullName = (_userData?['full_name'] as String?)?.trim();
    final displayName =
        (fullName != null && fullName.isNotEmpty) ? fullName : 'User';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Selamat Datang',
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withValues(alpha: 0.8),
            fontWeight: FontWeight.w400,
            letterSpacing: 0.2,
            height: 1.1,
          ),
        ),
        Text(
          'Halo, $displayName',
          style: const TextStyle(
            fontSize: 20,
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.1,
            height: 1.1,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  // Tampilan alamat pengguna
  Widget _buildAddressRow() {
    Widget content;

    if (_isFetching) {
      content = Row(
        children: [
          const Icon(Icons.location_on, color: Colors.white70, size: 16),
          const SizedBox(width: 6),
          _skeletonLine(width: 160, height: 10),
          const Spacer(),
          const Icon(Icons.keyboard_arrow_down, color: Colors.white70, size: 18),
        ],
      );
    } else {
      final address = (_userData?['home_address'] as String?)?.trim();
      final displayAddress = (address != null && address.isNotEmpty)
          ? address
          : 'Tambahkan alamat Anda';

      content = Row(
        children: [
          const Icon(Icons.location_on, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              displayAddress,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 18),
        ],
      );
    }

    return GestureDetector(
      onTap: _isFetching ? null : _openAddressMapPicker,
      child: content,
    );
  }

  // Bilah pencarian inline (aktif langsung filter)
  Widget _buildSearchBar() {
    return Container(
      height: _searchBarHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          const Icon(Icons.search, color: Color(0xFFAAAAAA), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Cari layanan yang Anda butuhkan',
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
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () => _searchController.clear(),
              child: const Padding(
                padding: EdgeInsets.only(right: 14),
                child: Icon(Icons.close, color: Color(0xFFAAAAAA), size: 20),
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.only(right: 14),
              child: Icon(Icons.mic, color: Color(0xFFAAAAAA), size: 22),
            ),
        ],
      ),
    );
  }

  // Tampilan memuat data
  Widget _skeletonLine({required double width, required double height}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }

  // Data banner informasi
  static const List<_BannerItem> _bannerItems = [
    _BannerItem(
      imageAsset: 'assets/banner/gambarlingkungan.webp',
      tag: 'Lingkungan',
    ),
    _BannerItem(
      imageAsset: 'assets/banner/gambardaurulang.webp',
      tag: 'Daur Ulang',
    ),
    _BannerItem(
      imageAsset: 'assets/banner/gambarzerowaste.webp',
      tag: 'Zero Waste',
    ),
    _BannerItem(
      imageAsset: 'assets/banner/gambarsampahplastik.webp',
      tag: 'Sampah Plastik',
    ),
    _BannerItem(
      imageAsset: 'assets/banner/gambargogreen.webp',
      tag: 'Go Green',
    ),
  ];

  Widget _buildBannerCarousel() {
    return SizedBox(
      height: 172,
      child: PageView.builder(
        controller: _bannerController,
        itemCount: _bannerItems.length,
        itemBuilder: (context, index) {
          final item = _bannerItems[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    item.imageAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF5DA1D2), Color(0xFF66B054)],
                        ),
                      ),
                      child: const Center(
                        child: Icon(Icons.image_outlined,
                            color: Colors.white54, size: 40),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 56,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.55),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        item.tag,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDotIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_bannerItems.length, (index) {
        final isActive = index == _currentBannerPage;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeInOut,
            width: isActive ? 20 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: isActive
                  ? const Color(0xFF5DA1D2)
                  : const Color(0xFFCCCCCC),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildOurServicesSection({String query = ''}) {
    // Data semua layanan
    final allServices = [
      (
        imagePath: 'assets/icons/pick_up.png',
        label: 'Penjemputan',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PickupWasteScreen()),
        ),
      ),
      (
        imagePath: 'assets/icons/recycling.png',
        label: 'Daur Ulang',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const RecyclingScreen()),
        ),
      ),
      (
        imagePath: 'assets/icons/waste_bank.png',
        label: 'Bank Sampah',
        onTap: _goToWasteBankDirectory,
      ),
      (
        imagePath: 'assets/icons/resi_coins.png',
        label: 'ResiCoins',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ResiCoinScreen()),
        ),
      ),
      (
        imagePath: 'assets/icons/green_tips.png',
        label: 'Tips Hijau',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const GreenTipsListScreen()),
        ),
      ),
    ];

    // Filter berdasarkan query
    final filtered = query.isEmpty
        ? allServices
        : allServices
            .where((s) =>
                s.label.toLowerCase().contains(query.toLowerCase()))
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            query.isEmpty ? 'Layanan Kami' : 'Hasil Pencarian',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ),
        const SizedBox(height: 12),

        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Center(
              child: Column(
                children: [
                  const Icon(Icons.search_off_rounded,
                      size: 48, color: Colors.black12),
                  const SizedBox(height: 12),
                  Text(
                    'Layanan "$query" tidak ditemukan',
                    style: const TextStyle(
                        fontSize: 13, color: Colors.black45),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: GridView.count(
              padding: EdgeInsets.zero,
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              childAspectRatio: 0.72,
              children: filtered
                  .map((s) => _buildServiceCard(
                        imagePath: s.imagePath,
                        label: s.label,
                        onTap: s.onTap,
                      ))
                  .toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildServiceCard({
    required String imagePath,
    required String label,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 1.0,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE8E8E8), width: 1.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: Image.asset(
                    imagePath,
                    width: 72,
                    height: 72,
                    fit: BoxFit.contain,
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A1A1A),
              height: 1.2,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// Model data banner
class _BannerItem {
  const _BannerItem({required this.imageAsset, required this.tag});
  final String imageAsset;
  final String tag;
}
