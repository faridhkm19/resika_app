import 'package:flutter/material.dart';
import '../widgets/gradient_continue_button.dart';
import '../widgets/resika_back_button.dart';
import 'sign_up_phone_screen.dart';

// Token warna konsisten dengan palet desain
const Color _kAccentBlue  = Color(0xFF5DA1D2);

// Model data kartu opsi peran pengguna
class _RoleData {
  final String id;
  final IconData icon;
  final String title;
  final String? description;
  final bool enabled;

  const _RoleData({
    required this.id,
    required this.icon,
    required this.title,
    this.description,
    this.enabled = false,
  });
}

// Layar pemilihan peran pengguna saat registrasi
class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  String? _selectedRole;

  static const List<_RoleData> _roles = [
    _RoleData(
      id: 'resident',
      icon: Icons.person,
      title: 'Warga',
      description: 'Jadwalkan dan pantau penjemputan sampah.',
      enabled: true,
    ),
    _RoleData(
      id: 'community',
      icon: Icons.volunteer_activism,
      title: 'Komunitas',
      description: 'Kelola kegiatan bersih-bersih komunitas.',
    ),
    _RoleData(
      id: 'operator',
      icon: Icons.local_shipping,
      title: 'Operator',
      description: 'Kelola permintaan dan rute penjemputan.',
    ),
    _RoleData(
      id: 'add_category',
      icon: Icons.person_add,
      title: 'Tambah Kategori',
    ),
  ];

  void _selectRole(String id) {
    setState(() => _selectedRole = id);
  }

  void _onContinue() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SignUpPhoneScreen()),
    );
  }

  // Widget kartu opsi peran
  Widget _buildRoleCard(_RoleData role) {
    final bool isSelected = _selectedRole == role.id;

    final Color borderColor =
        isSelected ? _kAccentBlue : Colors.grey.shade300;
    final double borderWidth = isSelected ? 2.0 : 1.2;

    Widget card = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: _kAccentBlue.withValues(alpha: 0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            role.icon,
            size: 36,
            color: isSelected ? _kAccentBlue : Colors.grey.shade500,
          ),
          const SizedBox(height: 10),
          Text(
            role.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isSelected
                  ? _kAccentBlue
                  : const Color(0xFF1A1A1A),
            ),
          ),
          if (role.description != null) ...[
            const SizedBox(height: 4),
            Text(
              role.description!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                height: 1.4,
                color: Color(0xFF888888),
              ),
            ),
          ],
        ],
      ),
    );

    // Bungkus kartu yang aktif dengan GestureDetector, sisanya pakai opacity.
    if (role.enabled) {
      return GestureDetector(
        onTap: () => _selectRole(role.id),
        child: card,
      );
    }

    // Kartu non-aktif: kurangi opacity dan cegah aksi klik.
    return Opacity(
      opacity: 0.42,
      child: AbsorbPointer(child: card),
    );
  }

  // Widget grid peran 2x2.
  Widget _buildRoleGrid() {
    const double spacing = 14.0;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: spacing,
        crossAxisSpacing: spacing,
        // Sesuaikan tinggi kartu dengan isinya.
        childAspectRatio: 1.0,
      ),
      itemCount: _roles.length,
      itemBuilder: (_, index) => _buildRoleCard(_roles[index]),
    );
  }

  // Build tampilan.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 8),

              // Tombol back.
              Align(
                alignment: Alignment.centerLeft,
                child: ResikaBackButton(
                  onPressed: () => Navigator.of(context).pop(),
                  isOnGradientBackground: false,
                ),
              ),

              const SizedBox(height: 20),

              // Judul.
              const Text(
                'Mendaftar Sebagai Apa?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),

              const SizedBox(height: 10),

              // Subjudul.
              const Text(
                'Pilih peran yang paling sesuai dengan penggunaan Anda.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Color(0xFF888888),
                ),
              ),

              const SizedBox(height: 28),

              // Grid peran.
              _buildRoleGrid(),

              const Spacer(),

              // Tombol lanjut.
              GradientContinueButton(
                label: 'Lanjutkan',
                isEnabled: _selectedRole != null,
                onPressed: _onContinue,
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
