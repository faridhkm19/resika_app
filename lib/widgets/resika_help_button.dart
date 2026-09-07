import 'package:flutter/material.dart';

// Tombol ikon bantuan dan FAQ informasi di sudut atas
class ResikaHelpButton extends StatelessWidget {
  const ResikaHelpButton({
    super.key,
    required this.onPressed,
  });

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 15,
      height: 44,
      child: OverflowBox(
        maxWidth: 44,
        maxHeight: 44,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(Icons.help_outline, size: 24, color: Colors.grey.shade500),
            splashRadius: 24,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: onPressed,
          ),
        ),
      ),
    );
  }
}
