import 'package:flutter/material.dart';

import 'resika_back_button.dart';

// Header standar halaman dengan tombol kembali, judul di tengah, dan trailing aksi opsional
class ResikaPageHeader extends StatelessWidget {
  const ResikaPageHeader({
    super.key,
    required this.title,
    required this.onBackPressed,
    this.trailing,
    this.isOnGradientBackground = false,
  });

  final String title;
  final VoidCallback onBackPressed;
  final Widget? trailing;
  final bool isOnGradientBackground;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ResikaBackButton(
          onPressed: onBackPressed,
          isOnGradientBackground: isOnGradientBackground,
        ),

        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ),

        trailing ?? const SizedBox(width: 7, height: 44),
      ],
    );
  }
}
