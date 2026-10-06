import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/error/app_exception.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/resicoin/providers/resicoin_providers.dart';
import '../widgets/loading_widgets.dart';
import '../widgets/resika_page_header.dart';
import 'transfer_resicoin_screen.dart';
import 'voucher_screen.dart';

const Color _kBlue  = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

class ResiCoinScreen extends ConsumerWidget {
  const ResiCoinScreen({super.key});

  ({String label, IconData icon, bool isCredit}) _txMeta(String type) {
    switch (type) {
      case 'earn_recycling':
        return (label: 'Daur Ulang',              icon: Icons.recycling,              isCredit: true);
      case 'transfer_in':
        return (label: 'Transfer Masuk',          icon: Icons.move_to_inbox,          isCredit: true);
      case 'earn_pickup':
        return (label: 'Penjemputan',             icon: Icons.local_shipping_rounded, isCredit: true);
      case 'spend_pickup':
        return (label: 'Pembayaran Penjemputan',  icon: Icons.shopping_bag_rounded,   isCredit: false);
      case 'redeem_voucher':
        return (label: 'Tukar Voucher',           icon: Icons.card_giftcard,          isCredit: false);
      case 'transfer_out':
        return (label: 'Transfer Keluar',         icon: Icons.send,                   isCredit: false);
      default:
        return (label: type, icon: Icons.toll_rounded, isCredit: true);
    }
  }

  String _formatDate(DateTime dt) {
    const months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Ambil saldo dari stream profil user yang sama dengan HomeScreen dan ProfileScreen
    final userAsync = ref.watch(currentUserProvider);
    // Ambil riwayat transaksi secara real-time
    final txAsync = ref.watch(userTransactionsProvider);

    final balance = userAsync.valueOrNull?.resicoinBalance ?? 0;
    final isLoadingUser = userAsync.isLoading;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: ResikaPageHeader(
                title        : 'ResiCoins',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),

            Expanded(
              child: isLoadingUser
                  ? SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Skeleton balance card
                          const SkeletonBox(
                            width: double.infinity,
                            height: 140,
                            borderRadius: 20,
                          ),
                          const SizedBox(height: 16),
                          // Skeleton action buttons
                          Row(
                            children: const [
                              Expanded(child: SkeletonBox(width: double.infinity, height: 68, borderRadius: 14)),
                              SizedBox(width: 12),
                              Expanded(child: SkeletonBox(width: double.infinity, height: 68, borderRadius: 14)),
                            ],
                          ),
                          const SizedBox(height: 28),
                          const SkeletonLine(width: 120, height: 15),
                          const SizedBox(height: 12),
                          // Skeleton transaction list
                          SkeletonList(
                            count: 5,
                            cardType: SkeletonCardType.generic,
                            padding: EdgeInsets.zero,
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        // Riverpod StreamProvider otomatis memperbarui — tidak perlu aksi manual
                      },
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _BalanceCard(balance: balance),

                            const SizedBox(height: 16),

                            Row(
                              children: [
                                Expanded(
                                  child: _ActionButton(
                                    icon : Icons.card_giftcard_outlined,
                                    label: 'Tukar Voucher',
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => const VoucherScreen()),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _ActionButton(
                                    icon : Icons.send_outlined,
                                    label: 'Transfer',
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => const TransferResiCoinScreen()),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 28),

                            const Text(
                              'Riwayat Transaksi',
                              style: TextStyle(
                                fontSize  : 15,
                                fontWeight: FontWeight.w700,
                                color     : Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Tampilkan daftar transaksi dengan penanganan loading dan error
                            txAsync.when(
                              loading: () => const SkeletonList(
                                count: 5,
                                cardType: SkeletonCardType.generic,
                                padding: EdgeInsets.zero,
                              ),
                              error: (e, _) => Center(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 24),
                                  child: Text(
                                    e is AppException ? e.message : 'Gagal memuat riwayat transaksi.',
                                    style: const TextStyle(fontSize: 13, color: Color(0xFF888888)),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                              data: (transactions) {
                                if (transactions.isEmpty) {
                                  return const _EmptyTransactions();
                                }
                                return ListView.separated(
                                  shrinkWrap    : true,
                                  physics       : const NeverScrollableScrollPhysics(),
                                  itemCount     : transactions.length,
                                  separatorBuilder: (_, index) => const Divider(height: 1, color: Color(0xFFE8E8E8)),
                                  itemBuilder   : (_, i) {
                                    final tx   = transactions[i];
                                    final meta = _txMeta(tx.type.value);
                                    return _TransactionTile(
                                      icon    : meta.icon,
                                      label   : meta.label,
                                      amount  : tx.amount,
                                      isCredit: meta.isCredit,
                                      date    : _formatDate(tx.createdAt),
                                      status  : tx.status.value,
                                    );
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData     icon;
  final String       label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding   : const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color       : const Color(0xFFF0F8FF),
          borderRadius: BorderRadius.circular(14),
          border      : Border.all(color: _kBlue.withValues(alpha: 0.20), width: 1.2),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: _kBlue),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize  : 12,
                fontWeight: FontWeight.w600,
                color     : Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance});
  final int balance;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient    : const LinearGradient(
          colors: [_kBlue, _kGreen],
          begin : Alignment.topLeft,
          end   : Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20)
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding   : const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color       : Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.toll_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              const Text(
                'Saldo ResiCoin',
                style: TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '$balance',
            style: const TextStyle(
              fontSize  : 42,
              fontWeight: FontWeight.bold,
              color     : Colors.white,
              height    : 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'koin',
            style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.80)),
          ),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.icon,
    required this.label,
    required this.amount,
    required this.isCredit,
    required this.date,
    required this.status,
  });

  final IconData icon;
  final String   label;
  final int      amount;
  final bool     isCredit;
  final String   date;
  final String   status;

  @override
  Widget build(BuildContext context) {
    final color  = isCredit ? _kGreen : const Color(0xFFE57373);
    final prefix = isCredit ? '+' : '-';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width     : 42,
            height    : 42,
            decoration: BoxDecoration(
              color       : isCredit
                  ? _kGreen.withValues(alpha: 0.10)
                  : const Color(0xFFE57373).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
                ),
                const SizedBox(height: 2),
                Text(
                  date,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$prefix$amount koin',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color),
              ),
              if (status == 'failed')
                const Text('Gagal', style: TextStyle(fontSize: 11, color: Color(0xFFE57373))),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          children: [
            Container(
              padding   : const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color       : const Color(0xFFF0F8FF),
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(Icons.toll_outlined, size: 36, color: _kBlue),
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum ada transaksi',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
            ),
            const SizedBox(height: 6),
            const Text(
              'Selesaikan penjemputan atau daur ulang\nuntuk mendapatkan ResiCoin pertamamu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF888888), height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
