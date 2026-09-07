import 'package:flutter/material.dart';

// Tombol aksi utama dengan efek animasi transisi dan gradasi warna
class GradientContinueButton extends StatelessWidget {
  const GradientContinueButton({
    super.key,
    required this.label,
    required this.isEnabled,
    required this.onPressed,
  });

  final String label;
  final bool isEnabled;
  final VoidCallback onPressed;

  static const Color _gradLeft  = Color(0xFF5DA1D2);
  static const Color _gradRight = Color(0xFF66B054);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isEnabled ? onPressed : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: isEnabled
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_gradLeft, _gradRight],
                )
              : null,
          color: isEnabled ? null : Colors.grey.shade300,
          boxShadow: isEnabled
              ? const [
                  BoxShadow(
                    color: Color(0x335DA1D2),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: isEnabled ? Colors.white : Colors.grey.shade600,
            ),
          ),
        ),
      ),
    );
  }
}
