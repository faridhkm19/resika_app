import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/error/app_exception.dart';

import '../features/content/providers/content_providers.dart';
import '../widgets/loading_widgets.dart';
import '../widgets/resika_page_header.dart';
import 'green_tip_detail_screen.dart';

const Color _kBlue = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

class GreenTipsListScreen extends ConsumerStatefulWidget {
  const GreenTipsListScreen({super.key});

  @override
  ConsumerState<GreenTipsListScreen> createState() => _GreenTipsListScreenState();
}

class _GreenTipsListScreenState extends ConsumerState<GreenTipsListScreen> {
  String _selectedCategory = 'Semua';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: ResikaPageHeader(
                title: 'Tips Hijau',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_kBlue, _kGreen],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pelajari Cara Menjaga Bumi',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Temukan langkah-langkah sederhana untuk gaya hidup yang lebih ramah lingkungan.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Expanded(
              child: ref.watch(greenTipsProvider).when(
                loading: () => const SingleChildScrollView(
                  physics: NeverScrollableScrollPhysics(),
                  child: SkeletonList(
                    count: 4,
                    cardType: SkeletonCardType.tips,
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 30),
                    spacing: 16,
                  ),
                ),
                error: (e, _) => Center(
                  child: Text(e is AppException ? e.message : 'Terjadi kesalahan'),
                ),
                data: (tips) {
                  final categories = ['Semua', ...tips.map((e) => e.category).toSet()];
                  final filteredTips = _selectedCategory == 'Semua'
                      ? tips
                      : tips.where((e) => e.category == _selectedCategory).toList();

                  return Column(
                    children: [
                      SizedBox(
                        height: 40,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          scrollDirection: Axis.horizontal,
                          itemCount: categories.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final cat = categories[index];
                            final isSelected = cat == _selectedCategory;
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedCategory = cat;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected ? _kBlue : Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected ? _kBlue : const Color(0xFFE8E8E8),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    cat,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                      color: isSelected ? Colors.white : const Color(0xFF555555),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                          itemCount: filteredTips.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final tip = filteredTips[index];
                            return GestureDetector(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => GreenTipDetailScreen(tip: tip),
                                  ),
                                );
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: const Color(0xFFE8E8E8)),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                      child: Image.network(
                                        tip.coverImageUrl,
                                        width: double.infinity,
                                        height: 160,
                                        fit: BoxFit.cover,
                                        loadingBuilder: (_, child, progress) {
                                          if (progress == null) return child;
                                          return const SkeletonBox(
                                            width: double.infinity,
                                            height: 160,
                                            borderRadius: 0,
                                          );
                                        },
                                        errorBuilder: (_, _, _) => Container(
                                          width: double.infinity,
                                          height: 160,
                                          color: const Color(0xFFE0E0E0),
                                          child: const Icon(Icons.image_not_supported, color: Colors.grey),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF0F8FF),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              tip.category.toUpperCase(),
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: _kBlue,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            tip.title,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF1A1A1A),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              const Icon(Icons.access_time_rounded, size: 14, color: Color(0xFF888888)),
                                              const SizedBox(width: 4),
                                              Text(
                                                '${tip.readTimeMinutes} mnt baca',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Color(0xFF888888),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
