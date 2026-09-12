import 'package:flutter/material.dart';

// Opsi pilihan interaktif dengan indikator radio
class ResikaSelectableOption extends StatelessWidget {
  const ResikaSelectableOption({
    super.key,
    this.icon,
    this.iconColor,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData? icon;
  final Color? iconColor;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  static const Color _kBlue = Color(0xFF5DA1D2);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10.0),
        child: Row(
          children: [
            // Indikator radio di bagian kiri
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? _kBlue : Colors.grey.shade400,
                  width: isSelected ? 7.0 : 1.5,
                ),
                color: Colors.white,
              ),
            ),

            const SizedBox(width: 14),

            // Ikon pendukung opsi pilihan
            if (icon != null) ...[
              Icon(
                icon,
                size: 20,
                color: iconColor,
              ),
              const SizedBox(width: 10),
            ],

            // Teks label opsi pilihan
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight:
                      isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected
                      ? const Color(0xFF1A1A1A)
                      : const Color(0xFF3A3A3A),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
