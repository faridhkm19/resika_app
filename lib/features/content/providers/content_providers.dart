import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/repository_providers.dart';
import '../domain/green_tip_model.dart';
import '../domain/level_config_model.dart';

// Fetch semua artikel Green Tips yang sudah dipublikasikan.
// Digunakan di GreenTipsListScreen.
final greenTipsProvider = FutureProvider<List<GreenTipModel>>((ref) {
  return ref.watch(contentRepositoryProvider).getGreenTips();
});

// Fetch konfigurasi level daur ulang — digunakan di RecyclingScreen untuk progress bar.
final levelConfigsProvider = FutureProvider<List<LevelConfigModel>>((ref) {
  return ref.watch(contentRepositoryProvider).getLevelConfigs();
});
