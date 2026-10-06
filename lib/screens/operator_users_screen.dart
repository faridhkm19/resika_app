import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/domain/user_model.dart';
import '../features/auth/providers/auth_providers.dart';
import '../widgets/loading_widgets.dart';

const Color _kBlue = Color(0xFF5DA1D2);
const Color _kGreen = Color(0xFF66B054);

class OperatorUsersScreen extends ConsumerStatefulWidget {
  const OperatorUsersScreen({super.key});

  @override
  ConsumerState<OperatorUsersScreen> createState() => _OperatorUsersScreenState();
}

class _OperatorUsersScreenState extends ConsumerState<OperatorUsersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.trim());
    });
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        _searchController.clear();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _UsersTab(
                  role: 'resident',
                  searchQuery: _searchQuery,
                  searchController: _searchController,
                ),
                _UsersTab(
                  role: 'courier',
                  searchQuery: _searchQuery,
                  searchController: _searchController,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [_kBlue, _kGreen],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Center(
                child: Text(
                  'Direktori Pengguna',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              tabs: const [
                Tab(text: 'Pengguna'),
                Tab(text: 'Kurir'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}


class _UsersTab extends ConsumerWidget {
  const _UsersTab({
    required this.role,
    required this.searchQuery,
    required this.searchController,
  });

  final String role;
  final String searchQuery;
  final TextEditingController searchController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncUsers = ref.watch(allUsersProvider);

    if (asyncUsers.isLoading) {
      final double bottomPad = MediaQuery.of(context).padding.bottom + 100;
      return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: SkeletonList(
          count: 8,
          cardType: SkeletonCardType.generic,
          padding: EdgeInsets.fromLTRB(24, 16, 24, bottomPad),
        ),
      );
    }

    if (asyncUsers.hasError) {
      return Center(child: Text('Error: ${asyncUsers.error}'));
    }

    final allDocs = asyncUsers.valueOrNull ?? [];
    final filteredByRole = allDocs.where((u) => u.role.value == role).toList();

    // Urutkan lokal berdasarkan nama
    filteredByRole.sort((a, b) {
      final aName = a.fullName.toLowerCase();
      final bName = b.fullName.toLowerCase();
      return aName.compareTo(bName);
    });

    final filtered = searchQuery.isEmpty
        ? filteredByRole
        : filteredByRole.where((user) {
            final name = user.fullName.toLowerCase();
            final phone = user.phoneNumber;
            final q = searchQuery.toLowerCase();
            return name.contains(q) || phone.contains(q);
          }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    const Icon(
                      Icons.search,
                      color: Color(0xFFAAAAAA),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: searchController,
                        decoration: InputDecoration(
                          hintText: role == 'resident'
                              ? 'Cari nama atau nomor HP pengguna...'
                              : 'Cari nama atau nomor HP kurir...',
                          hintStyle: const TextStyle(
                            color: Color(0xFFAAAAAA),
                            fontSize: 13,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ),
                    if (searchQuery.isNotEmpty)
                      GestureDetector(
                        onTap: () => searchController.clear(),
                        child: const Padding(
                          padding: EdgeInsets.only(right: 14),
                          child: Icon(
                            Icons.close,
                            color: Color(0xFFAAAAAA),
                            size: 20,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 16),
                  ],
                ),
              ),
            ),

            Expanded(
              child: filtered.isEmpty
                  ? _buildEmptyState(allDocs.isEmpty)
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(24, 8, 24, MediaQuery.of(context).padding.bottom + 100),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final user = filtered[index];
                        return _UserCard(user: user, role: role);
                      },
                    ),
            ),
          ],
        );
  }

  Widget _buildEmptyState(bool noData) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              role == 'courier'
                  ? Icons.delivery_dining_outlined
                  : Icons.people_outline,
              size: 56,
              color: Colors.black12,
            ),
            const SizedBox(height: 16),
            Text(
              noData
                  ? role == 'courier'
                        ? 'Belum ada kurir terdaftar'
                        : 'Belum ada pengguna terdaftar'
                  : 'Tidak ditemukan hasil pencarian',
              style: const TextStyle(color: Colors.black45, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            if (noData && role == 'courier') ...[
              const SizedBox(height: 8),
              const Text(
                'Kurir ditambahkan secara manual\nmelalui Firebase Console',
                style: TextStyle(color: Colors.black38, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}


class _UserCard extends StatelessWidget {
  const _UserCard({required this.user, required this.role});

  final UserModel user;
  final String role;

  @override
  Widget build(BuildContext context) {
    final name = user.fullName.isNotEmpty ? user.fullName : 'Pengguna';
    final phone = user.phoneNumber.isNotEmpty ? user.phoneNumber : '-';
    final email = user.email.isNotEmpty ? user.email : '-';
    final photo = user.profilePhotoUrl;
    final isActive = user.operatorStatus == 'active';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.grey.shade100,
            backgroundImage: photo.isNotEmpty
                ? CachedNetworkImageProvider(photo)
                : null,
            child: photo.isEmpty
                ? const Icon(Icons.person, color: Colors.black38, size: 24)
                : null,
          ),
          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A1A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (role == 'courier') ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (isActive ? _kGreen : Colors.grey).withValues(
                            alpha: 0.1,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isActive ? 'Aktif' : 'Nonaktif',
                          style: TextStyle(
                            color: isActive ? _kGreen : Colors.grey,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),

                Row(
                  children: [
                    const Icon(
                      Icons.phone_outlined,
                      size: 13,
                      color: Colors.black45,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      phone,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),

                Row(
                  children: [
                    const Icon(
                      Icons.email_outlined,
                      size: 13,
                      color: Colors.black45,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        email,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
