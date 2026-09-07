import 'package:flutter/material.dart';

// Tombol navigasi kembali dengan penyesuaian kontras latar belakang
class ResikaBackButton extends StatelessWidget {
  const ResikaBackButton({
    super.key,
    required this.onPressed,
    this.isOnGradientBackground = false,
  });

  final VoidCallback onPressed;
  final bool isOnGradientBackground;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 15,
      height: 44,
      child: OverflowBox(
        maxWidth: 44,
        maxHeight: 44,
        child: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          iconSize: 22,
          color: isOnGradientBackground ? Colors.white : Colors.black87,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(
            minWidth: 44,
            minHeight: 44,
          ),
          splashRadius: 24,
          onPressed: onPressed,
        ),
      ),
    );
  }
}
