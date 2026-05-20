import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../models/servicemodels.dart';
import '../../services/admin_user_deletion_service.dart';
import '../auth/loginscreen.dart';
import '../shared/servicedetailspage.dart';

class AdminPanelPage extends StatefulWidget {
  final Map<String, dynamic> adminData;

  const AdminPanelPage({super.key, required this.adminData});

  @override
  State<AdminPanelPage> createState() => _AdminPanelPageState();
}

class _AdminPanelPageState extends State<AdminPanelPage>
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late final TabController _tabController;
  final TextEditingController _userSearchController = TextEditingController();
  final TextEditingController _listingSearchController =
      TextEditingController();
  final TextEditingController _reportSearchController = TextEditingController();

  String _userSearch = '';
  String _listingSearch = '';
  String _reportSearch = '';
  String _reportStatusFilter = 'Pending';

  static const int _pageSize = 10;
  int _usersPage = 0;
  int _listingsPage = 0;
  int _reportsPage = 0;

  final Map<String, String> _userNameCache = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _userSearchController.dispose();
    _listingSearchController.dispose();
    _reportSearchController.dispose();
    super.dispose();
  }

  Future<String> _getUserNameById(String userId) async {
    if (_userNameCache.containsKey(userId)) {
      return _userNameCache[userId]!;
    }

    final userDoc = await _firestore.collection('users').doc(userId).get();
    final userData = userDoc.data();
    final name = (userData?['name'] as String?)?.trim();
    final resolvedName = (name != null && name.isNotEmpty) ? name : 'Unknown';
    _userNameCache[userId] = resolvedName;
    return resolvedName;
  }

  Future<Map<String, dynamic>> _getListingRating(String listingId) async {
    final ratingsSnapshot = await _firestore
        .collection('services')
        .doc(listingId)
        .collection('ratings')
        .get();

    if (ratingsSnapshot.docs.isEmpty) {
      return {'average': 0.0, 'count': 0};
    }

    var total = 0.0;
    for (final doc in ratingsSnapshot.docs) {
      total += (doc.data()['rating'] as num?)?.toDouble() ?? 0.0;
    }

    return {
      'average': total / ratingsSnapshot.docs.length,
      'count': ratingsSnapshot.docs.length,
    };
  }

  Future<Map<String, dynamic>> _getUserRating(String userId) async {
    final serviceSnapshot = await _firestore
        .collection('services')
        .where('providerId', isEqualTo: userId)
        .get();

    var total = 0.0;
    var count = 0;

    for (final serviceDoc in serviceSnapshot.docs) {
      final ratingsSnapshot =
          await serviceDoc.reference.collection('ratings').get();
      for (final ratingDoc in ratingsSnapshot.docs) {
        total += (ratingDoc.data()['rating'] as num?)?.toDouble() ?? 0.0;
        count++;
      }
    }

    if (count == 0) {
      return {'average': 0.0, 'count': 0};
    }

    return {
      'average': total / count,
      'count': count,
    };
  }

  Future<void> _deleteUser(
    BuildContext context,
    QueryDocumentSnapshot<Object?> userDoc,
    Map<String, dynamic> userData,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete User'),
        content: Text(
          'Delete ${userData['name'] ?? 'this user'} and related data?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) {
      return;
    }

    try {
      await AdminUserDeletionService().deleteUserAndRelatedData(
        userId: userDoc.id,
        email: userData['email'] as String?,
      );

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${userData['name'] ?? 'User'} deleted.')),
      );
    } catch (e) {
      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete user: $e')),
      );
    }
  }

  Future<void> _toggleListingStatus(
      BuildContext context, String listingId, String currentStatus) async {
    final nextStatus =
        currentStatus.toLowerCase() == 'inactive' ? 'active' : 'inactive';

    await _firestore.collection('services').doc(listingId).update({
      'status': nextStatus,
    });

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Listing set to $nextStatus.')),
    );
  }

  Future<void> _deleteListing(
      BuildContext context, String listingId, String listingName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Listing'),
        content: Text('Delete "$listingName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) {
      return;
    }

    await _firestore.collection('services').doc(listingId).delete();

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$listingName deleted.')),
    );
  }

  Future<void> _resolveReport(String reportId) async {
    await _firestore.collection('reports').doc(reportId).update({
      'status': 'resolved',
      'resolvedAt': Timestamp.now(),
    });
  }

  Future<void> _dismissReport(String reportId) async {
    await _firestore.collection('reports').doc(reportId).update({
      'status': 'dismissed',
      'dismissedAt': Timestamp.now(),
    });
  }

  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await FirebaseAuth.instance.signOut();

                if (!context.mounted) {
                  return;
                }

                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => LoginScreen()),
                  (route) => false,
                );
              },
              child: const Text('Logout', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummaryCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
    required String label,
    required Stream<int> valueStream,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: StreamBuilder<int>(
        stream: valueStream,
        builder: (context, snapshot) {
          final value = snapshot.data ?? 0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: iconBackground,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: iconColor, size: 22),
                  ),
                  const Spacer(),
                  Text(
                    '$value',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF101828),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  color: Color(0xFF344054),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Stream<int> _countStream(String collection) {
    return _firestore.collection(collection).snapshots().map((snapshot) {
      return snapshot.docs.length;
    });
  }

  Stream<int> _pendingReportCountStream() {
    return _firestore
        .collection('reports')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Stream<int> _activeListingCountStream() {
    return _firestore.collection('services').snapshots().map((snapshot) {
      return snapshot.docs.where((doc) {
        final data = doc.data();
        final status = (data['status'] as String?)?.toLowerCase() ?? 'active';
        return status != 'inactive';
      }).length;
    });
  }

  int _effectivePage(int requestedPage, int itemCount) {
    if (itemCount <= 0) {
      return 0;
    }

    final lastPage = (itemCount - 1) ~/ _pageSize;
    if (requestedPage < 0) {
      return 0;
    }
    if (requestedPage > lastPage) {
      return lastPage;
    }
    return requestedPage;
  }

  Widget _buildPaginationControls({
    required int currentPage,
    required int totalItems,
    required ValueChanged<int> onPageChanged,
  }) {
    final totalPages =
        totalItems == 0 ? 1 : ((totalItems - 1) ~/ _pageSize) + 1;
    final canGoBack = currentPage > 0;
    final canGoNext = currentPage < totalPages - 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Color(0xFFE5E7EB)),
        ),
      ),
      child: Row(
        children: [
          OutlinedButton.icon(
            onPressed: canGoBack ? () => onPageChanged(currentPage - 1) : null,
            icon: const Icon(Icons.arrow_back, size: 16),
            label: const Text('Previous'),
          ),
          const Spacer(),
          Text(
            'Page ${currentPage + 1} of $totalPages',
            style: const TextStyle(
              color: Color(0xFF344054),
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          OutlinedButton.icon(
            onPressed: canGoNext ? () => onPageChanged(currentPage + 1) : null,
            icon: const Icon(Icons.arrow_forward, size: 16),
            label: const Text('Next'),
          ),
        ],
      ),
    );
  }

  Widget _buildUsersTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _userSearchController,
            onChanged: (value) {
              setState(() {
                _userSearch = value.trim().toLowerCase();
                _usersPage = 0;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search users...',
              prefixIcon: const Icon(Icons.search, color: Color(0xFF98A2B3)),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD0D5DD)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD0D5DD)),
              ),
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: const [
              Expanded(
                flex: 3,
                child: Text(
                  'User',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1D2939),
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'Email',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1D2939),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'Rating',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1D2939),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'Action',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1D2939),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('users').snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final filteredUsers = snapshot.data!.docs.where((doc) {
                final user = doc.data() as Map<String, dynamic>;
                final name = (user['name'] as String? ?? '').toLowerCase();
                final email = (user['email'] as String? ?? '').toLowerCase();

                if (_userSearch.isEmpty) {
                  return true;
                }

                return name.contains(_userSearch) ||
                    email.contains(_userSearch);
              }).toList();

              if (filteredUsers.isEmpty) {
                return const Center(child: Text('No users found.'));
              }

              final currentPage =
                  _effectivePage(_usersPage, filteredUsers.length);
              final startIndex = currentPage * _pageSize;
              final endIndex = (startIndex + _pageSize > filteredUsers.length)
                  ? filteredUsers.length
                  : startIndex + _pageSize;
              final pagedUsers = filteredUsers.sublist(startIndex, endIndex);

              return Column(
                children: [
                  Expanded(
                    child: ListView.separated(
                      itemCount: pagedUsers.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final userDoc = pagedUsers[index];
                        final user = userDoc.data() as Map<String, dynamic>;
                        final imageUrl = (user['imageUrl'] as String?) ?? '';
                        final name = user['name'] as String? ?? 'Unknown';
                        final email = user['email'] as String? ?? '-';

                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundImage: imageUrl.isNotEmpty
                                          ? NetworkImage(imageUrl)
                                          : null,
                                      child: imageUrl.isEmpty
                                          ? const Icon(Icons.person)
                                          : null,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        name,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: Color(0xFF101828),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: Text(
                                  email,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      const TextStyle(color: Color(0xFF344054)),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: FutureBuilder<Map<String, dynamic>>(
                                  future: _getUserRating(userDoc.id),
                                  builder: (context, ratingSnapshot) {
                                    if (!ratingSnapshot.hasData) {
                                      return const Text('-');
                                    }

                                    final average =
                                        (ratingSnapshot.data!['average'] as num)
                                            .toDouble();
                                    final count =
                                        ratingSnapshot.data!['count'] as int;

                                    if (count == 0) {
                                      return const Text('-');
                                    }

                                    return Text(
                                      '${average.toStringAsFixed(1)} ($count)',
                                      style: const TextStyle(
                                          color: Color(0xFF344054)),
                                    );
                                  },
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Center(
                                  child: IconButton(
                                    onPressed: () {
                                      _deleteUser(context, userDoc, user);
                                    },
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                      size: 20,
                                    ),
                                    tooltip: 'Delete user',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  _buildPaginationControls(
                    currentPage: currentPage,
                    totalItems: filteredUsers.length,
                    onPageChanged: (nextPage) {
                      setState(() {
                        _usersPage = nextPage;
                      });
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildListingsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _listingSearchController,
            onChanged: (value) {
              setState(() {
                _listingSearch = value.trim().toLowerCase();
                _listingsPage = 0;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search listings...',
              prefixIcon: const Icon(Icons.search, color: Color(0xFF98A2B3)),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD0D5DD)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD0D5DD)),
              ),
            ),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('services').snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final filteredListings = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final title = (data['title'] as String? ?? '').toLowerCase();
                final description =
                    (data['description'] as String? ?? '').toLowerCase();

                if (_listingSearch.isEmpty) {
                  return true;
                }

                return title.contains(_listingSearch) ||
                    description.contains(_listingSearch);
              }).toList();

              if (filteredListings.isEmpty) {
                return const Center(child: Text('No listings found.'));
              }

              final currentPage =
                  _effectivePage(_listingsPage, filteredListings.length);
              final startIndex = currentPage * _pageSize;
              final endIndex =
                  (startIndex + _pageSize > filteredListings.length)
                      ? filteredListings.length
                      : startIndex + _pageSize;
              final pagedListings =
                  filteredListings.sublist(startIndex, endIndex);

              return Column(
                children: [
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: pagedListings.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final listingDoc = pagedListings[index];
                        final data = listingDoc.data() as Map<String, dynamic>;
                        final service = ServiceModel.fromJson({
                          ...data,
                          'id': listingDoc.id,
                        });
                        final imageUrl = service.imageUrl;
                        final status = ((data['status'] as String?) ?? 'active')
                            .toLowerCase();
                        final isActive = status != 'inactive';

                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFD0D5DD)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: imageUrl.isNotEmpty
                                        ? Image.network(
                                            imageUrl,
                                            width: 86,
                                            height: 86,
                                            fit: BoxFit.cover,
                                          )
                                        : Container(
                                            width: 86,
                                            height: 86,
                                            color: Colors.grey.shade200,
                                            child: const Icon(Icons.image),
                                          ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          service.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 28,
                                            fontWeight: FontWeight.w500,
                                            color: Color(0xFF111827),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        FutureBuilder<Map<String, dynamic>>(
                                          future: _getListingRating(service.id),
                                          builder: (context, ratingSnapshot) {
                                            final average =
                                                (ratingSnapshot.data?['average']
                                                            as num?)
                                                        ?.toDouble() ??
                                                    0.0;
                                            final count = ratingSnapshot
                                                    .data?['count'] as int? ??
                                                0;

                                            return Text(
                                              '⭐⭐⭐⭐⭐ ${average.toStringAsFixed(1)} ($count)',
                                              style: const TextStyle(
                                                color: Color(0xFF344054),
                                                fontSize: 18,
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: FutureBuilder<String>(
                                      future:
                                          _getUserNameById(service.providerId),
                                      builder: (context, sellerSnapshot) {
                                        final sellerName =
                                            sellerSnapshot.data ?? 'Unknown';
                                        return Text(
                                          'Seller: $sellerName',
                                          style: const TextStyle(
                                              color: Color(0xFF344054)),
                                        );
                                      },
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      'Price: RM ${service.price.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                          color: Color(0xFF344054)),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Category: ${service.category}',
                                      style: const TextStyle(
                                          color: Color(0xFF344054)),
                                    ),
                                  ),
                                  Expanded(
                                    child: Row(
                                      children: [
                                        const Text(
                                          'Status: ',
                                          style: TextStyle(
                                              color: Color(0xFF344054)),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: isActive
                                                ? const Color(0xFFC8E6C9)
                                                : const Color(0xFFE4E7EC),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            isActive ? 'Active' : 'Inactive',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: isActive
                                                  ? const Color(0xFF2E7D32)
                                                  : const Color(0xFF475467),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => ServiceDetailsPage(
                                              service: service,
                                            ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(
                                          Icons.visibility_outlined,
                                          size: 18),
                                      label: const Text('View'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFFE8F0FE),
                                        foregroundColor:
                                            const Color(0xFF1D4ED8),
                                        elevation: 0,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        _toggleListingStatus(
                                            context, service.id, status);
                                      },
                                      icon: Icon(
                                        isActive
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 18,
                                      ),
                                      label: Text(isActive ? 'Hide' : 'Unhide'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFFFFF3CD),
                                        foregroundColor:
                                            const Color(0xFF9A6700),
                                        elevation: 0,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        _deleteListing(
                                            context, service.id, service.title);
                                      },
                                      icon: const Icon(Icons.delete_outline,
                                          size: 18),
                                      label: const Text(
                                        'Delete',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFFFFEBEE),
                                        foregroundColor: Colors.red,
                                        elevation: 0,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  _buildPaginationControls(
                    currentPage: currentPage,
                    totalItems: filteredListings.length,
                    onPageChanged: (nextPage) {
                      setState(() {
                        _listingsPage = nextPage;
                      });
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) {
      return 'Unknown date';
    }

    final date = timestamp.toDate();
    return '${date.month}/${date.day}/${date.year}';
  }

  Widget _buildReportStatusChip(String status) {
    final normalized = status.toLowerCase();
    Color bg;
    Color fg;
    String label;

    if (normalized == 'resolved') {
      bg = const Color(0xFFC8E6C9);
      fg = const Color(0xFF2E7D32);
      label = 'Resolved';
    } else if (normalized == 'dismissed') {
      bg = const Color(0xFFE4E7EC);
      fg = const Color(0xFF475467);
      label = 'Dismissed';
    } else {
      bg = const Color(0xFFF6E8A6);
      fg = const Color(0xFF8A6D1D);
      label = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildReportsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _reportSearchController,
            onChanged: (value) {
              setState(() {
                _reportSearch = value.trim().toLowerCase();
                _reportsPage = 0;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search reports...',
              prefixIcon: const Icon(Icons.search, color: Color(0xFF98A2B3)),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD0D5DD)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD0D5DD)),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: DropdownButtonFormField<String>(
            initialValue: _reportStatusFilter,
            items: const [
              DropdownMenuItem(value: 'All Status', child: Text('All Status')),
              DropdownMenuItem(value: 'Pending', child: Text('Pending')),
              DropdownMenuItem(value: 'Resolved', child: Text('Resolved')),
              DropdownMenuItem(value: 'Dismissed', child: Text('Dismiss')),
            ],
            onChanged: (value) {
              if (value == null) {
                return;
              }
              setState(() {
                _reportStatusFilter = value;
                _reportsPage = 0;
              });
            },
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('reports')
                .orderBy('reportedAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final filteredReports = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final status =
                    (data['status'] as String? ?? 'pending').toLowerCase();

                if (_reportStatusFilter != 'All Status' &&
                    status != _reportStatusFilter.toLowerCase()) {
                  return false;
                }

                if (_reportSearch.isEmpty) {
                  return true;
                }

                final reporterName =
                    (data['reporterName'] as String? ?? '').toLowerCase();
                final reportType =
                    (data['reportType'] as String? ?? '').toLowerCase();
                final listingName =
                    (data['reportedListingTitle'] as String? ?? '')
                        .toLowerCase();
                final userName =
                    (data['reportedUserName'] as String? ?? '').toLowerCase();
                final description =
                    (data['description'] as String? ?? '').toLowerCase();

                final searchable =
                    '$reporterName $reportType $listingName $userName $description';

                return searchable.contains(_reportSearch);
              }).toList();

              if (filteredReports.isEmpty) {
                return const Center(child: Text('No reports found.'));
              }

              final currentPage =
                  _effectivePage(_reportsPage, filteredReports.length);
              final startIndex = currentPage * _pageSize;
              final endIndex = (startIndex + _pageSize > filteredReports.length)
                  ? filteredReports.length
                  : startIndex + _pageSize;
              final pagedReports =
                  filteredReports.sublist(startIndex, endIndex);

              return Column(
                children: [
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: pagedReports.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final reportDoc = pagedReports[index];
                        final data = reportDoc.data() as Map<String, dynamic>;
                        final status = (data['status'] as String? ?? 'pending')
                            .toLowerCase();
                        final reporterName =
                            data['reporterName'] as String? ?? 'Unknown';
                        final reportCategory =
                            (data['reportCategory'] as String? ?? 'listing')
                                .toLowerCase();
                        final reportType =
                            data['reportType'] as String? ?? 'Other';
                        final description = data['description'] as String? ??
                            'No description provided.';
                        final dateText =
                            _formatDate(data['reportedAt'] as Timestamp?);
                        final isListingReport = reportCategory == 'listing';
                        final targetLabel = isListingReport
                            ? 'Reported listing:'
                            : 'Reported user:';
                        final targetName = isListingReport
                            ? (data['reportedListingTitle'] as String? ??
                                'Unknown listing')
                            : (data['reportedUserName'] as String? ??
                                'Unknown user');

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFD0D5DD)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFEBEE),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: const Icon(Icons.error_outline,
                                        color: Colors.red),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Reported by: $reporterName',
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  color: Color(0xFF1F2A44),
                                                ),
                                              ),
                                            ),
                                            _buildReportStatusChip(status),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          targetLabel,
                                          style: const TextStyle(
                                            color: Color(0xFF1F2A44),
                                            fontSize: 15,
                                          ),
                                        ),
                                        Text(
                                          targetName,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            color: Color(0xFF111827),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '$reportType - $dateText',
                                          style: const TextStyle(
                                            color: Colors.red,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          description,
                                          style: const TextStyle(
                                            color: Color(0xFF1F2A44),
                                            fontSize: 15,
                                            height: 1.3,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (status == 'pending') ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () {
                                          _resolveReport(reportDoc.id);
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF08A045),
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                        child: const Text('Resolve'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () {
                                          _dismissReport(reportDoc.id);
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF475467),
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                        child: const Text('Dismiss'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  _buildPaginationControls(
                    currentPage: currentPage,
                    totalItems: filteredReports.length,
                    onPageChanged: (nextPage) {
                      setState(() {
                        _reportsPage = nextPage;
                      });
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: SafeArea(
        child: DefaultTabController(
          length: 3,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                decoration: const BoxDecoration(
                  color: Color(0xFF43A047),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Admin Dashboard',
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'UNIMAS Side Quest Management',
                            style: TextStyle(
                              fontSize: 23,
                              color: Color(0xFFE0EAFF),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _logout(context),
                      icon: const Icon(Icons.logout, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    _buildSummaryCard(
                      icon: Icons.group_outlined,
                      iconColor: const Color(0xFF2563EB),
                      iconBackground: const Color(0xFFDBEAFE),
                      label: 'Total Users',
                      valueStream: _countStream('users'),
                    ),
                    const SizedBox(height: 10),
                    _buildSummaryCard(
                      icon: Icons.description_outlined,
                      iconColor: const Color(0xFF16A34A),
                      iconBackground: const Color(0xFFD1FADF),
                      label: 'Total Listings',
                      valueStream: _countStream('services'),
                    ),
                    const SizedBox(height: 10),
                    _buildSummaryCard(
                      icon: Icons.flag_outlined,
                      iconColor: const Color(0xFFDC2626),
                      iconBackground: const Color(0xFFFEE2E2),
                      label: 'Pending Reports',
                      valueStream: _pendingReportCountStream(),
                    ),
                    const SizedBox(height: 10),
                    _buildSummaryCard(
                      icon: Icons.check_circle_outline,
                      iconColor: const Color(0xFF9333EA),
                      iconBackground: const Color(0xFFEDE9FE),
                      label: 'Active Listings',
                      valueStream: _activeListingCountStream(),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: screenHeight * 0.95,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFD0D5DD)),
                        ),
                        child: Column(
                          children: [
                            TabBar(
                              controller: _tabController,
                              labelColor: const Color(0xFF1D4ED8),
                              unselectedLabelColor: const Color(0xFF344054),
                              indicatorColor: const Color(0xFF1D4ED8),
                              tabs: const [
                                Tab(text: 'Users'),
                                Tab(text: 'Listings'),
                                Tab(text: 'Reports'),
                              ],
                            ),
                            const Divider(height: 1),
                            Expanded(
                              child: TabBarView(
                                controller: _tabController,
                                children: [
                                  _buildUsersTab(),
                                  _buildListingsTab(),
                                  _buildReportsTab(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
