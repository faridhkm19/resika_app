// Kumpulan enum terpusat untuk seluruh nilai field Firestore yang terbatas.
// Semua nilai getter harus identik dengan string yang disimpan di Firestore.
// Jangan pindahkan enum ini ke file terpisah karena digunakan lintas fitur.

// ─────────────────────────────────────────────
// Role pengguna di collection users
// ─────────────────────────────────────────────
enum UserRole {
  resident,
  operator,
  community;

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (e) => e.value == value.trim().toLowerCase(),
      orElse: () => UserRole.resident,
    );
  }

  String get value {
    switch (this) {
      case UserRole.resident:
        return 'resident';
      case UserRole.operator:
        return 'operator';
      case UserRole.community:
        return 'community';
    }
  }
}

// ─────────────────────────────────────────────
// Status state machine di collection pickup_requests
// ─────────────────────────────────────────────
enum PickupStatus {
  draft,
  pendingAcceptance,
  scheduled,
  inProcess,
  delayed,
  finished,
  cancelled;

  static PickupStatus fromString(String value) {
    return PickupStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => PickupStatus.draft,
    );
  }

  String get value {
    switch (this) {
      case PickupStatus.draft:
        return 'draft';
      case PickupStatus.pendingAcceptance:
        return 'pending_acceptance';
      case PickupStatus.scheduled:
        return 'scheduled';
      case PickupStatus.inProcess:
        return 'in_process';
      case PickupStatus.delayed:
        return 'delayed';
      case PickupStatus.finished:
        return 'finished';
      case PickupStatus.cancelled:
        return 'cancelled';
    }
  }
}

// ─────────────────────────────────────────────
// Jenis kendaraan penjemputan di pickup_requests
// Nilai diambil dari kode aktual operator_pickup_detail_screen.dart
// ─────────────────────────────────────────────
enum VehicleType {
  motorRodaTiga,
  mobilPickUp,
  trukKontainer;

  static VehicleType fromString(String value) {
    final normalized = value.toLowerCase().replaceAll(' ', '_');
    // Toleransi terhadap variasi lama di Firestore (motor_tiga_roda, mobil_pickup, dsb)
    if (normalized == 'motor_roda_tiga' || normalized == 'motor_tiga_roda') {
      return VehicleType.motorRodaTiga;
    }
    if (normalized == 'mobil_pick_up' || normalized == 'mobil_pickup') {
      return VehicleType.mobilPickUp;
    }
    if (normalized == 'truk_kontainer') {
      return VehicleType.trukKontainer;
    }
    return VehicleType.motorRodaTiga;
  }

  String get value {
    switch (this) {
      case VehicleType.motorRodaTiga:
        return 'motor_roda_tiga';
      case VehicleType.mobilPickUp:
        return 'mobil_pick_up';
      case VehicleType.trukKontainer:
        return 'truk_kontainer';
    }
  }
}

// ─────────────────────────────────────────────
// Kategori jenis sampah di waste_items dan recycling_reports
// Nilai menggunakan huruf kapital awal sesuai data aktual di Firestore
// ─────────────────────────────────────────────
enum WasteCategory {
  plastic,
  paper,
  cardboard,
  glass,
  metal,
  electronic,
  textile,
  foam; // Gabus / Busa

  /// Menerima nilai Inggris ('Plastic') MAUPUN nama Indonesia ('Plastik') dari UI.
  static WasteCategory fromString(String value) {
    final v = value.toLowerCase().trim();
    switch (v) {
      case 'plastic':
      case 'plastik':      return WasteCategory.plastic;
      case 'paper':
      case 'kertas':       return WasteCategory.paper;
      case 'cardboard':
      case 'kardus':       return WasteCategory.cardboard;
      case 'glass':
      case 'kaca':         return WasteCategory.glass;
      case 'metal':
      case 'logam':        return WasteCategory.metal;
      case 'electronic':
      case 'elektronik':   return WasteCategory.electronic;
      case 'textile':
      case 'tekstil':      return WasteCategory.textile;
      case 'foam':
      case 'gabus / busa':
      case 'gabus':
      case 'busa':         return WasteCategory.foam;
      default:             return WasteCategory.plastic;
    }
  }

  /// Label tampilan Bahasa Indonesia untuk UI.
  String get label {
    switch (this) {
      case WasteCategory.plastic:    return 'Plastik';
      case WasteCategory.paper:      return 'Kertas';
      case WasteCategory.cardboard:  return 'Kardus';
      case WasteCategory.glass:      return 'Kaca';
      case WasteCategory.metal:      return 'Logam';
      case WasteCategory.electronic: return 'Elektronik';
      case WasteCategory.textile:    return 'Tekstil';
      case WasteCategory.foam:       return 'Gabus / Busa';
    }
  }

  /// Nilai yang disimpan ke Firestore (Inggris, huruf kapital awal).
  String get value {
    switch (this) {
      case WasteCategory.plastic:    return 'Plastic';
      case WasteCategory.paper:      return 'Paper';
      case WasteCategory.cardboard:  return 'Cardboard';
      case WasteCategory.glass:      return 'Glass';
      case WasteCategory.metal:      return 'Metal';
      case WasteCategory.electronic: return 'Electronic';
      case WasteCategory.textile:    return 'Textile';
      case WasteCategory.foam:       return 'Foam';
    }
  }
}

// ─────────────────────────────────────────────
// Ukuran volume sampah di waste_items
// ─────────────────────────────────────────────
enum WasteSize {
  small,
  medium,
  large;

  /// Menerima nilai Inggris ('Small','Medium','Large') MAUPUN
  /// label Indonesia ('Kecil','Sedang','Besar') dari UI.
  static WasteSize fromString(String value) {
    final v = value.toLowerCase().trim();
    switch (v) {
      case 'small':
      case 'kecil':  return WasteSize.small;
      case 'medium':
      case 'sedang': return WasteSize.medium;
      case 'large':
      case 'besar':  return WasteSize.large;
      default:       return WasteSize.small;
    }
  }

  /// Label tampilan Bahasa Indonesia untuk UI.
  String get label {
    switch (this) {
      case WasteSize.small:  return 'Kecil';
      case WasteSize.medium: return 'Sedang';
      case WasteSize.large:  return 'Besar';
    }
  }

  /// Nilai yang disimpan ke Firestore (Inggris, huruf kapital awal).
  String get value {
    switch (this) {
      case WasteSize.small:  return 'Small';
      case WasteSize.medium: return 'Medium';
      case WasteSize.large:  return 'Large';
    }
  }

  /// Reward koin yang diberikan per item berdasarkan ukuran.
  int get coins {
    switch (this) {
      case WasteSize.small:  return 10;
      case WasteSize.medium: return 20;
      case WasteSize.large:  return 30;
    }
  }

  /// Harga estimasi per item berdasarkan ukuran.
  int get price {
    switch (this) {
      case WasteSize.small:  return 5000;
      case WasteSize.medium: return 10000;
      case WasteSize.large:  return 15000;
    }
  }
}

// ─────────────────────────────────────────────
// Status verifikasi laporan daur ulang
// ─────────────────────────────────────────────
enum RecyclingVerificationStatus {
  pending,
  approved,
  rejected;

  static RecyclingVerificationStatus fromString(String value) {
    return RecyclingVerificationStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => RecyclingVerificationStatus.pending,
    );
  }

  String get value {
    switch (this) {
      case RecyclingVerificationStatus.pending:
        return 'pending';
      case RecyclingVerificationStatus.approved:
        return 'approved';
      case RecyclingVerificationStatus.rejected:
        return 'rejected';
    }
  }
}

// ─────────────────────────────────────────────
// Metode pembayaran penjemputan
// Nilai mengikuti label yang disimpan di kode aktual pickup_summary_sheet.dart
// ─────────────────────────────────────────────
enum PaymentMethod {
  cash,
  qris,
  resiCoins,
  resiCoinsPlusCash,
  resiCoinsGlusQris;

  static PaymentMethod fromString(String value) {
    return PaymentMethod.values.firstWhere(
      (e) => e.value == value,
      orElse: () => PaymentMethod.cash,
    );
  }

  String get value {
    switch (this) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.qris:
        return 'QRIS';
      case PaymentMethod.resiCoins:
        return 'ResiCoins';
      case PaymentMethod.resiCoinsPlusCash:
        return 'ResiCoins+Cash';
      case PaymentMethod.resiCoinsGlusQris:
        return 'ResiCoins+QRIS';
    }
  }
}

// ─────────────────────────────────────────────
// Tipe transaksi ResiCoin di collection resicoin_transactions
// Nilai mengikuti string aktual yang ditulis di kode pickup_summary_sheet.dart,
// recycling_reward_service.dart, voucher_screen.dart, dan transfer_resicoin_screen.dart
// ─────────────────────────────────────────────
enum TransactionType {
  earnRecycling,
  earnPickup,
  redeemVoucher,
  transferOut,
  transferIn,
  spendPickup;

  static TransactionType fromString(String value) {
    return TransactionType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => TransactionType.earnRecycling,
    );
  }

  String get value {
    switch (this) {
      case TransactionType.earnRecycling:
        return 'earn_recycling';
      case TransactionType.earnPickup:
        return 'earn_pickup';
      case TransactionType.redeemVoucher:
        return 'redeem_voucher';
      case TransactionType.transferOut:
        return 'transfer_out';
      case TransactionType.transferIn:
        return 'transfer_in';
      case TransactionType.spendPickup:
        return 'spend_pickup';
    }
  }
}

// ─────────────────────────────────────────────
// Status transaksi ResiCoin di collection resicoin_transactions
// ─────────────────────────────────────────────
enum TransactionStatus {
  success,
  failed,
  completed;

  static TransactionStatus fromString(String value) {
    return TransactionStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => TransactionStatus.success,
    );
  }

  String get value {
    switch (this) {
      case TransactionStatus.success:
        return 'success';
      case TransactionStatus.failed:
        return 'failed';
      case TransactionStatus.completed:
        return 'completed';
    }
  }
}

// ─────────────────────────────────────────────
// Status pembayaran di collection pickup_requests
// ─────────────────────────────────────────────
enum PaymentStatus {
  pending,
  simulatedSuccess;

  static PaymentStatus fromString(String value) {
    return PaymentStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => PaymentStatus.pending,
    );
  }

  String get value {
    switch (this) {
      case PaymentStatus.pending:
        return 'pending';
      case PaymentStatus.simulatedSuccess:
        return 'simulated_success';
    }
  }
}

// ─────────────────────────────────────────────
// Status pelacakan kendaraan di subcollection tracking_logs
// ─────────────────────────────────────────────
enum TrackingStatus {
  pickingUp,
  returning;

  static TrackingStatus fromString(String value) {
    return TrackingStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => TrackingStatus.pickingUp,
    );
  }

  String get value {
    switch (this) {
      case TrackingStatus.pickingUp:
        return 'picking_up';
      case TrackingStatus.returning:
        return 'returning';
    }
  }
}
