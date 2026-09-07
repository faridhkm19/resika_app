import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'green_tips_screen.dart';
import 'pickup_address_map_screen.dart';
import 'pickup_waste_screen.dart';
import 'recycling_screen.dart';
import 'resi_coin_screen.dart';
import 'waste_bank_directory_screen.dart';

// Token warna konsisten dengan Design System
const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

// Layar beranda utama aplikasi Resika
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _userData;
  bool _isFetching = true;

  // Subscription realtime Firestore agar nama pengguna selalu sinkron
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;

  static const double _searchBarHeight = 56.0;

  final PageController _bannerController = PageController();
  int _currentBannerPage = 0;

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
  }

  @override
  void dispose() {
    _userSub?.cancel();
    _bannerController.dispose();
    super.dispose();
  }

  // Memantau profil pengguna aktif secara realtime dari Firestore
  // Setiap perubahan data (misal nama) langsung terefleksi di UI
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

  // Membuka peta pemilihan alamat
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
        // Perbarui state lokal agar tampilan heading langsung berubah
        setState(() {
          _userData ??= {};
          _userData!['home_address'] = newAddress;
        });

        // Simpan ke Firestore agar PickupLocationScreen bisa membacanya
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

  // Membuka modal pencarian layanan
  void _openServiceSearch() {
    showSearch(
      context: context,
      delegate: _ServiceSearchDelegate(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Area header gradasi atas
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

            // Carousel banner informasi
            const SizedBox(height: 16),
            _buildBannerCarousel(),

            const SizedBox(height: 10),
            _buildDotIndicator(),

            // Bagian menu layanan utama
            const SizedBox(height: 20),
            _buildOurServicesSection(),

            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  // Header profil, salam sapa, dan ikon notifikasi
  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Foto profil pengguna.
        _buildAvatar(),
        const SizedBox(width: 12),

        // Teks sapaan pengguna.
        Expanded(child: _buildGreeting()),

        // Ikon notifikasi dengan badge merah.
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

  // Widget sapaan pengguna.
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

  // Baris alamat pengguna.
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

  // Search bar dengan tampilan read-only.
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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          onTap: _openServiceSearch,
          borderRadius: BorderRadius.circular(30),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                // Ikon search.
                const Icon(Icons.search, color: Color(0xFFAAAAAA), size: 22),
                const SizedBox(width: 10),

                // Input teks placeholder (read-only).
                Expanded(
                  child: TextField(
                    readOnly: true,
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

                // Ikon mikrofon (placeholder).
                const Icon(Icons.mic, color: Color(0xFFAAAAAA), size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Skeleton placeholder saat data sedang dimuat.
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

  // Model data banner carousel
  static const List<_BannerItem> _bannerItems = [
    _BannerItem(
      imageUrl: '',
      tag: 'Lingkungan',
    ),
    _BannerItem(
      imageUrl: '',
      tag: 'Daur Ulang',
    ),
    _BannerItem(
      imageUrl: '',
      tag: 'Zero Waste',
    ),
    _BannerItem(
      imageUrl: '',
      tag: 'Sampah Plastik',
    ),
    _BannerItem(
      imageUrl: '',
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
                  Image.network(
                    item.imageUrl,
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
                    loadingBuilder: (_, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        color: const Color(0xFFD0E8F5),
                        child: const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  Color(0xFF5DA1D2)),
                            ),
                          ),
                        ),
                      );
                    },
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

  Widget _buildOurServicesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Layanan Kami',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ),
        const SizedBox(height: 12),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: GridView.count(
            padding: EdgeInsets.zero,
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            childAspectRatio: 0.72,
            children: [
              _buildServiceCard(
                imagePath: 'assets/icons/pick_up.png',
                label: 'Penjemputan',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PickupWasteScreen()),
                ),
              ),
              _buildServiceCard(
                imagePath: 'assets/icons/recycling.png',
                label: 'Daur Ulang',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RecyclingScreen()),
                ),
              ),
              _buildServiceCard(
                imagePath: 'assets/icons/waste_bank.png',
                label: 'Bank Sampah',
                onTap: _goToWasteBankDirectory,
              ),
              _buildServiceCard(
                imagePath: 'assets/icons/resi_coins.png',
                label: 'ResiCoins',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ResiCoinScreen()),
                ),
              ),
              _buildServiceCard(
                imagePath: 'assets/icons/green_tips.png',
                label: 'Tips Hijau',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const GreenTipsScreen()),
                ),
              ),
            ],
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

// Model data untuk item banner carousel
class _BannerItem {
  const _BannerItem({required this.imageUrl, required this.tag});
  final String imageUrl;
  final String tag;
}

// Delegate pencarian layanan di beranda
class _ServiceSearchDelegate extends SearchDelegate<String?> {
  final List<Map<String, dynamic>> services = [
    {'name': 'Penjemputan', 'icon': 'assets/icons/pick_up.png', 'screen': () => const PickupWasteScreen()},
    {'name': 'Daur Ulang', 'icon': 'assets/icons/recycling.png', 'screen': () => const RecyclingScreen()},
    {'name': 'Bank Sampah', 'icon': 'assets/icons/waste_bank.png', 'screen': () => const WasteBankDirectoryScreen()},
    {'name': 'ResiCoins', 'icon': 'assets/icons/resi_coins.png', 'screen': () => const ResiCoinScreen()},
    {'name': 'Tips Hijau', 'icon': 'assets/icons/green_tips.png', 'screen': () => const GreenTipsScreen()},
  ];

  @override
  String get searchFieldLabel => 'Cari layanan yang Anda butuhkan';

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () {
            query = '';
          },
        ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSuggestions(context);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSuggestions(context);
  }

  Widget _buildSuggestions(BuildContext context) {
    final suggestions = services.where((s) {
      return (s['name'] as String).toLowerCase().contains(query.toLowerCase());
    }).toList();

    if (suggestions.isEmpty) {
      return const Center(
        child: Text('Layanan tidak ditemukan', style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.builder(
      itemCount: suggestions.length,
      itemBuilder: (context, index) {
        final service = suggestions[index];
        return ListTile(
          leading: Image.asset(
            service['icon'] as String,
            width: 36,
            height: 36,
            fit: BoxFit.contain,
          ),
          title: Text(
            service['name'] as String,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A1A1A),
            ),
          ),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => (service['screen'] as Function)()),
            );
          },
        );
      },
    );
  }
}
