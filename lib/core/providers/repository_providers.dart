import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/data/firebase_auth_repository.dart';
import '../../features/content/data/content_repository.dart';
import '../../features/content/data/firestore_content_repository.dart';
import '../../features/pickup/data/pickup_repository.dart';
import '../../features/pickup/data/firestore_pickup_repository.dart';
import '../../features/recycling/data/recycling_repository.dart';
import '../../features/recycling/data/firestore_recycling_repository.dart';
import '../../features/resicoin/data/resicoin_repository.dart';
import '../../features/resicoin/data/firestore_resicoin_repository.dart';
import '../../features/voucher/data/voucher_repository.dart';
import '../../features/voucher/data/firestore_voucher_repository.dart';
import '../../features/waste_bank/data/waste_bank_repository.dart';
import '../../features/waste_bank/data/firestore_waste_bank_repository.dart';

// Daftarkan setiap repository sebagai Provider singleton.
// Seluruh widget tree menggunakan instance yang sama selama aplikasi berjalan.

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(),
);

final pickupRepositoryProvider = Provider<PickupRepository>(
  (ref) => FirestorePickupRepository(),
);

final recyclingRepositoryProvider = Provider<RecyclingRepository>(
  (ref) => FirestoreRecyclingRepository(),
);

final resiCoinRepositoryProvider = Provider<ResiCoinRepository>(
  (ref) => FirestoreResiCoinRepository(),
);

final wasteBankRepositoryProvider = Provider<WasteBankRepository>(
  (ref) => FirestoreWasteBankRepository(),
);

final voucherRepositoryProvider = Provider<VoucherRepository>(
  (ref) => FirestoreVoucherRepository(),
);

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => FirestoreContentRepository(),
);
