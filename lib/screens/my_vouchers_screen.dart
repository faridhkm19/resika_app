import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/error/app_exception.dart';
import '../features/resicoin/providers/resicoin_providers.dart';
import '../features/voucher/domain/used_voucher_model.dart';
import '../widgets/loading_widgets.dart';
import '../widgets/resika_page_header.dart';

const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

class MyVouchersScreen extends ConsumerWidget {
  const MyVouchersScreen({super.key});

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Ambil daftar voucher yang sudah ditukar oleh user yang login
    final vouchersAsync = ref.watch(userUsedVouchersProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: ResikaPageHeader(
                title: 'Voucher Saya',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: vouchersAsync.when(
                loading: () => const SkeletonList(
                  count: 4,
                  cardType: SkeletonCardType.generic,
                  padding: EdgeInsets.fromLTRB(20, 16, 20, 40),
                ),
                error: (e, _) => Center(
                  child: Text(
                    e is AppException ? e.message : 'Gagal memuat voucher.',
                    style: const TextStyle(fontSize: 14, color: Color(0xFF888888)),
                    textAlign: TextAlign.center,
                  ),
                ),
                data: (vouchers) {
                  if (vouchers.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.card_giftcard_outlined, size: 48, color: Color(0xFFCCCCCC)),
                          SizedBox(height: 12),
                          Text(
                            'Belum ada voucher yang ditukar',
                            style: TextStyle(fontSize: 14, color: Color(0xFF888888)),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                    itemCount: vouchers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final voucher = vouchers[index];
                      return _VoucherCard(
                        voucher: voucher,
                        dateStr: _formatDate(voucher.redeemedAt),
                      );
                    },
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

class _VoucherCard extends StatelessWidget {
  const _VoucherCard({
    required this.voucher,
    required this.dateStr,
  });

  final UsedVoucherModel voucher;
  final String dateStr;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8E8E8), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 50, height: 50,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_kBlue, _kGreen]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.card_giftcard, size: 26, color: Colors.white),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    voucher.voucherName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Text(
                        'Kode: ',
                        style: TextStyle(fontSize: 12, color: Color(0xFF888888)),
                      ),
                      Text(
                        voucher.code,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: _kBlue,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ditukar pada: $dateStr',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
