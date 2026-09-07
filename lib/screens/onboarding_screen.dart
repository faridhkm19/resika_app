import 'package:flutter/material.dart';
import '../widgets/resika_back_button.dart';
import 'sign_up_login_sheet.dart';

// Gradasi warna gelombang latar belakang
const Color _kGradientLeft = Color(0xFF5DA1D2);
const Color _kGradientRight = Color(0xFF66B054);

// Custom painter untuk menggambar efek gelombang melengkung di latar atas
class _WavePainter extends CustomPainter {
  const _WavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double waveBottom = size.height * 0.45;

    final Paint paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_kGradientLeft, _kGradientRight],
      ).createShader(Rect.fromLTWH(0, 0, size.width, waveBottom));

    final Path path = Path()
      ..moveTo(0, 0)
      ..lineTo(0, waveBottom - size.height * 0.07)
      ..cubicTo(
        size.width * 0.25, waveBottom + size.height * 0.045,
        size.width * 0.75, waveBottom - size.height * 0.06,
        size.width, waveBottom,
      )
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Model data slide pengenalan fitur onboarding
class _OnboardingPageData {
  final String imagePath;
  final String title;
  final String description;

  const _OnboardingPageData({
    required this.imagePath,
    required this.title,
    required this.description,
  });
}

// Layar orientasi awal onboarding aplikasi
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingPageData> _pages = [
    _OnboardingPageData(
      imagePath: 'assets/icons/pick_up.png',
      title: 'Penjemputan Sampah',
      description:
          'Jadwalkan penjemputan sampah dari rumah dengan mudah. '
          'Praktis dan menjaga lingkungan tetap bersih.',
    ),
    _OnboardingPageData(
      imagePath: 'assets/icons/recycling.png',
      title: 'Daur Ulang',
      description:
          'Pilah sampah Anda dengan mudah untuk didaur ulang. '
          'Bantu ciptakan lingkungan yang lebih bersih dan berkelanjutan.',
    ),
    _OnboardingPageData(
      imagePath: 'assets/icons/resi_coins.png',
      title: 'ResiCoins',
      description:
          'Dapatkan poin dari setiap aktivitas pengelolaan sampah. '
          'Tukarkan ResiCoins dengan hadiah menarik dan jadilah agen perubahan hijau.',
    ),
  ];

  void onFinishOnboarding() {
    showSignUpLoginSheet(context);
  }

  void _handleNextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      onFinishOnboarding();
    }
  }

  void _handlePreviousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // Build helpers
  Widget _buildImageCircle(String imagePath) {
    return Container(
      width: 160,
      height: 160,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Image.asset(
          imagePath,
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  Widget _buildPage(_OnboardingPageData data, double screenHeight) {
    const double kHeaderOffset = 56.0;
    final double waveBottomScreen = screenHeight * 0.38;
    final double waveBottomInSlot = waveBottomScreen - kHeaderOffset;
    const double circleRadius = 80.0;
    final double circleTop = waveBottomInSlot - circleRadius;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: circleTop,
          left: 0,
          right: 0,
          child: Center(child: _buildImageCircle(data.imagePath)),
        ),
        Positioned(
          top: waveBottomInSlot + circleRadius + 24,
          left: 24,
          right: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                data.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                data.description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: Color(0xFF555555),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDotIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_pages.length, (index) {
        final bool isActive = index == _currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 20 : 8,
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: isActive
                ? const Color(0xFF5DA1D2)
                : const Color(0xFFCCCCCC),
          ),
        );
      }),
    );
  }

  Widget _buildBottomNav() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: onFinishOnboarding,
            child: const Text(
              'Lewati',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF5DA1D2),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          _buildDotIndicator(),
          GestureDetector(
            onTap: _handleNextPage,
            child: Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: const [_kGradientLeft, _kGradientRight],

                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x335DA1D2),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_forward,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: const _WavePainter()),
            ),
            Column(
              children: [
                const SizedBox(height: 56),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _pages.length,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (context, index) =>
                        _buildPage(_pages[index], screenHeight),
                  ),
                ),
                _buildBottomNav(),
              ],
            ),

            // ---- Back button — only on pages 2 and 3 ----
            if (_currentPage > 0)
              Positioned(
                top: 8,
                left: 24,
                child: ResikaBackButton(
                  onPressed: _handlePreviousPage,
                  isOnGradientBackground: true,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
