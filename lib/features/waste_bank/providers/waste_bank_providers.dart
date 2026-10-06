import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/repository_providers.dart';
import '../domain/waste_bank_model.dart';

// Fetch daftar bank sampah aktif (one-time, di-cache oleh Riverpod).
// Digunakan di WasteBankDirectoryScreen dan WasteBankFullMapScreen.
final activeBanksProvider = FutureProvider<List<WasteBankModel>>((ref) {
  return ref.watch(wasteBankRepositoryProvider).getActiveBanks();
});
