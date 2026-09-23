import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'help_center_screen.dart';
import 'onboarding_screen.dart';
import 'operator_edit_profile_screen.dart';

const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);
const Color _kError = Color(0xFFE57373);

class OperatorProfileScreen extends StatefulWidget {
  const OperatorProfileScreen({super.key});

  @override
  State<OperatorProfileScreen> createState() => _OperatorProfileScreenState();
}

class _OperatorProfileScreenState extends State<OperatorProfileScreen> {
  Map<String, dynamic>? _userData;
  bool _isFetching = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) { setState(() => _isFetching = false); return; }
    try {
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots()
          .listen((doc) {
        if (mounted) {
          setState(() {
            _userData   = doc.data();
            _isFetching = false;
          });
        }
      });
    } catch (_) {
      if (mounted) setState(() => _isFetching = false);
    }
  }

  // ── Logout ───────────────────────────────────────────────────────────────────

  void _confirmLogout() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _kError.withValues(alpha: 0.1),
                border: Border.all(color: _kError.withValues(alpha: 0.3)),
              ),
              child: const Icon(Icons.logout_rounded, color: _kError, size: 26),
            ),
            const SizedBox(height: 14),
            const Text(
              'Keluar dari Akun?',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Anda akan keluar dari akun operator Resika Anda.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF888888), height: 1.5),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFDDDDDD)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Batal',
                      style: TextStyle(
                          color: Color(0xFF555555), fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      await FirebaseAuth.instance.signOut();
                      if (mounted) {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                              builder: (_) => const OnboardingScreen()),
                          (route) => false,
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kError,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Keluar',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Notifikasi (placeholder) ──────────────────────────────────────────────────

  void _showNotificationInfo() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [_kBlue, _kGreen],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Icon(Icons.notifications_outlined,
                  color: Colors.white, size: 28),
            ),
            const SizedBox(height: 14),
            const Text(
              'Pengaturan Notifikasi',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A)),
            ),
            const SizedBox(height: 8),
            const Text(
              'Notifikasi otomatis dikirim saat ada permintaan\npenjemputan atau laporan daur ulang baru.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 13, color: Color(0xFF888888), height: 1.5),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_kBlue, _kGreen]),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text(
                    'Mengerti',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 100),
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  _buildProfilePhotoSection(),
                  const SizedBox(height: 28),
                  _buildMenuSection(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Header gradien + avatar ───────────────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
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
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: const [
              Center(
                child: Text(
                  'Profil Operator',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Bagian foto profil dan nama ────────────────────────────────────────────────
  Widget _buildProfilePhotoSection() {
    final photoUrl = (_userData?['profile_photo_url'] as String?) ?? '';
    final fullName = ((_userData?['full_name'] as String?)?.trim().isEmpty ?? true)
        ? 'Operator'
        : (_userData!['full_name'] as String).trim();
    final email = FirebaseAuth.instance.currentUser?.email ?? '-';

    return Column(
      children: [
        // Avatar lingkaran
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
          child: ClipOval(
            child: _isFetching
                ? Container(
                    color: const Color(0xFFD0E8F5),
                    child: const Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(_kBlue),
                        ),
                      ),
                    ),
                  )
                : (photoUrl.isNotEmpty)
                    ? CachedNetworkImage(
                        imageUrl: photoUrl,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => Container(
                          color: const Color(0xFFD0E8F5),
                          child: const Icon(Icons.person,
                              color: _kBlue, size: 52),
                        ),
                        errorWidget: (_, _, _) => Container(
                          color: const Color(0xFFD0E8F5),
                          child: const Icon(Icons.person,
                              color: _kBlue, size: 52),
                        ),
                      )
                    : Container(
                        color: const Color(0xFFD0E8F5),
                        child: const Icon(Icons.person,
                            color: _kBlue, size: 52),
                      ),
          ),
        ),
        const SizedBox(height: 14),

        // Nama
        _isFetching
            ? Container(
                width: 140,
                height: 20,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDDDDD),
                  borderRadius: BorderRadius.circular(6),
                ),
              )
            : Text(
                fullName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                  letterSpacing: 0.1,
                ),
                textAlign: TextAlign.center,
              ),
        const SizedBox(height: 4),

        // Email
        _isFetching
            ? Container(
                width: 100,
                height: 14,
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEEEEE),
                  borderRadius: BorderRadius.circular(6),
                ),
              )
            : Text(
                email,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF888888),
                ),
                textAlign: TextAlign.center,
              ),
        const SizedBox(height: 14),

        // Badge "Operator"
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F3FA),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _kBlue.withValues(alpha: 0.3)),
          ),
          child: const Text(
            'Operator',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: _kBlue,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }

  // ── Daftar menu ──────────────────────────────────────────────────────────────

  Widget _buildMenuSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            _buildMenuTile(
              icon: Icons.person_outline_rounded,
              title: 'Informasi Akun',
              subtitle: 'Ubah nama dan nomor HP',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const OperatorEditProfileScreen()),
              ),
              isLast: false,
            ),
            _buildDivider(),
            _buildMenuTile(
              icon: Icons.notifications_outlined,
              title: 'Notifikasi',
              subtitle: 'Pengaturan notifikasi push',
              onTap: _showNotificationInfo,
              isLast: false,
            ),
            _buildDivider(),
            _buildMenuTile(
              icon: Icons.help_outline_rounded,
              title: 'Bantuan',
              subtitle: 'Pusat bantuan dan FAQ',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HelpCenterScreen()),
              ),
              isLast: false,
            ),
            _buildDivider(),
            _buildMenuTile(
              icon: Icons.logout_rounded,
              title: 'Keluar',
              subtitle: null,
              onTap: _confirmLogout,
              isDestructive: true,
              isLast: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String? subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
    bool isLast = false,
  }) {
    final iconColor = isDestructive ? const Color(0xFFE53935) : _kBlue;
    final iconBgColor =
        isDestructive ? const Color(0xFFFFEDED) : const Color(0xFFEEF6FF);
    final textColor =
        isDestructive ? const Color(0xFFE53935) : const Color(0xFF1A1A1A);

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: isLast
              ? const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                )
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                // Ikon item dengan latar lingkaran tipis
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 14),

                // Label & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF888888)),
                        ),
                      ]
                    ],
                  ),
                ),

                // Panah kanan (disembunyikan untuk opsi destruktif)
                if (!isDestructive)
                  const Icon(Icons.chevron_right_rounded,
                      color: Color(0xFFBBBBBB), size: 22),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return const Divider(
      height: 1,
      indent: 70,
      endIndent: 18,
      color: Color(0xFFF0F0F0),
    );
  }
}
