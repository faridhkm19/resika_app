// lib/widgets/loading_widgets.dart
//
// Centralized loading indicator widgets untuk Resika App.
// Terdiri dari:
//   � SkeletonBox         � kotak shimmer generik
//   � SkeletonLine        � baris teks shimmer
//   � SkeletonFormField   � field form (label + input placeholder)
//   � SkeletonCard        � card placeholder generik
//   � SkeletonPickupCard  � skeleton card penjemputan
//   � SkeletonTipsCard    � skeleton kartu artikel/tips
//   � SkeletonOperatorCard� skeleton kartu daftar operator
//   � SkeletonList        � daftar N buah skeleton card
//   � FullScreenLoader    � layar penuh spinner biru
//   � InlineSpinner       � spinner kecil untuk tombol / inline

import 'package:flutter/material.dart';

const Color _kShimmerBase      = Color(0xFFE8E8E8);
const Color _kShimmerHighlight = Color(0xFFF5F5F5);
const Color _kBlue             = Color(0xFF5DA1D2);

// --- 1. SkeletonBox ---------------------------------------------------------

class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  final double width;
  final double height;
  final double borderRadius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Color?> _color;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _color = ColorTween(
      begin: _kShimmerBase,
      end: _kShimmerHighlight,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _color,
      builder: (_, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: _color.value ?? _kShimmerBase,
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
      ),
    );
  }
}

// --- 2. SkeletonLine --------------------------------------------------------

class SkeletonLine extends StatelessWidget {
  const SkeletonLine({super.key, required this.width, this.height = 13});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) =>
      SkeletonBox(width: width, height: height, borderRadius: 6);
}

// --- 3. SkeletonFormField ---------------------------------------------------

class SkeletonFormField extends StatelessWidget {
  const SkeletonFormField({super.key, this.labelWidth = 100});
  final double labelWidth;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonLine(width: labelWidth, height: 13),
        const SizedBox(height: 6),
        const SkeletonBox(width: double.infinity, height: 52, borderRadius: 12),
      ],
    );
  }
}

// --- 4. SkeletonCard --------------------------------------------------------

class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.showLeadingCircle = true});
  final bool showLeadingCircle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8E8E8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showLeadingCircle) ...[
            const SkeletonBox(width: 50, height: 50, borderRadius: 25),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonLine(width: double.infinity),
                const SizedBox(height: 8),
                SkeletonLine(
                    width: MediaQuery.of(context).size.width * 0.45),
                const SizedBox(height: 8),
                SkeletonLine(
                    width: MediaQuery.of(context).size.width * 0.3,
                    height: 11),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- 5. SkeletonPickupCard --------------------------------------------------

class SkeletonPickupCard extends StatelessWidget {
  const SkeletonPickupCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8E8E8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              SkeletonLine(width: 90, height: 11),
              SkeletonLine(width: 60, height: 11),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const SkeletonBox(width: 50, height: 50, borderRadius: 25),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLine(
                        width: MediaQuery.of(context).size.width * 0.55),
                    const SizedBox(height: 8),
                    const SkeletonLine(width: 80, height: 11),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --- 6. SkeletonTipsCard ----------------------------------------------------

class SkeletonTipsCard extends StatelessWidget {
  const SkeletonTipsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8E8E8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(16)),
            child: const SkeletonBox(
                width: double.infinity, height: 160, borderRadius: 0),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonLine(width: 70, height: 20),
                SizedBox(height: 10),
                SkeletonLine(width: double.infinity, height: 16),
                SizedBox(height: 6),
                SkeletonLine(width: 180, height: 16),
                SizedBox(height: 10),
                SkeletonLine(width: 80, height: 11),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- 7. SkeletonOperatorCard -------------------------------------------------

class SkeletonOperatorCard extends StatelessWidget {
  const SkeletonOperatorCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8E8E8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              SkeletonLine(width: 80, height: 11),
              SkeletonLine(width: 60, height: 20),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const SkeletonBox(width: 40, height: 40, borderRadius: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLine(
                        width: MediaQuery.of(context).size.width * 0.4),
                    const SizedBox(height: 6),
                    SkeletonLine(
                        width: MediaQuery.of(context).size.width * 0.55),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const SkeletonLine(width: double.infinity, height: 11),
          const SizedBox(height: 6),
          const SkeletonLine(width: 140, height: 11),
        ],
      ),
    );
  }
}

// --- 8. SkeletonList --------------------------------------------------------

enum SkeletonCardType { generic, pickup, tips, operator }

class SkeletonList extends StatelessWidget {
  const SkeletonList({
    super.key,
    this.count = 5,
    this.cardType = SkeletonCardType.generic,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.spacing = 12,
  });

  final int count;
  final SkeletonCardType cardType;
  final EdgeInsets padding;
  final double spacing;

  Widget _buildCard() {
    switch (cardType) {
      case SkeletonCardType.pickup:   return const SkeletonPickupCard();
      case SkeletonCardType.tips:     return const SkeletonTipsCard();
      case SkeletonCardType.operator: return const SkeletonOperatorCard();
      case SkeletonCardType.generic:  return const SkeletonCard();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: padding,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: count,
      separatorBuilder: (_, _) => SizedBox(height: spacing),
      itemBuilder: (_, _) => _buildCard(),
    );
  }
}

// --- 9. FullScreenLoader ----------------------------------------------------

/// Spinner biru di tengah � gunakan untuk loading seluruh halaman.
class FullScreenLoader extends StatelessWidget {
  const FullScreenLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(
        width: 32,
        height: 32,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(_kBlue),
        ),
      ),
    );
  }
}

// --- 10. InlineSpinner ------------------------------------------------------

/// Spinner kecil untuk tombol atau area inline.
/// Default putih (untuk latar biru). Gunakan color: _kBlue untuk latar terang.
class InlineSpinner extends StatelessWidget {
  const InlineSpinner({
    super.key,
    this.size = 20,
    this.strokeWidth = 2.0,
    this.color = Colors.white,
  });

  final double size;
  final double strokeWidth;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        strokeWidth: strokeWidth,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}
