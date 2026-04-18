// Simplified homepage.dart retaining search icon toggle for search bar
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../profile/profilepage.dart'; // Import the ProfilePage
import '../favorites/favoritespage.dart'; // Import the FavoritesPage
import '../chat/chatscreen.dart'; // Import the ChatScreen
import '../auth/loginscreen.dart';
import 'homecontent.dart'; // Separated HomeContent
import '../profile/otheruserprofile.dart'; // Import OtherUserProfile
import 'package:cloud_firestore/cloud_firestore.dart';

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showUserResults = false;
  String _selectedCategoryFilter = 'All';
  String _selectedPriceTypeFilter = 'All';

  static const List<String> _categoryFilters = [
    'All',
    'Service',
    'Food',
    'Tutoring',
    'Goods',
    'Other',
  ];

  static const List<String> _priceTypeFilters = [
    'All',
    'Fixed Price',
    'Per Hour',
    'Negotiable',
  ];

  final List<Widget> _screens = [
    HomeContent(),
    FavoritesPage(),
    ProfilePage(),
  ];

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Service':
        return Icons.design_services;
      case 'Food':
        return Icons.restaurant;
      case 'Tutoring':
        return Icons.school;
      case 'Goods':
        return Icons.shopping_bag;
      case 'Other':
        return Icons.widgets;
      default:
        return Icons.grid_view;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        titleSpacing: 12,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'lib/src/images/app_logo.png',
                width: 30,
                height: 30,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'UNIMAS Side Quest',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ChatScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _handleLogout,
          ),
          _ProfileActionAvatar(
            onTap: () {
              setState(() {
                _selectedIndex = 2;
              });
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _selectedIndex == 0 ? _buildHomeBody() : _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.green.shade100,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(
              icon: Icon(Icons.favorite), label: "Favorites"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.green.shade900,
        unselectedItemColor: Colors.green.shade600,
        onTap: _onItemTapped,
      ),
    );
  }

  Widget _buildHomeBody() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1F7A42), Color(0xFF43A047)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Connect with Student\nEntrepreneurs',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 44,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Discover services, food, tutoring, and\nmore from your fellow students.',
                  style: TextStyle(
                    color: Color(0xFFE8F5E9),
                    fontSize: 18,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search for services, food, tutoring...',
                    hintStyle: const TextStyle(color: Color(0xFFC8E6C9)),
                    prefixIcon:
                        const Icon(Icons.search, color: Color(0xFFC8E6C9)),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close,
                                color: Color(0xFFC8E6C9)),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                                _showUserResults = false;
                              });
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white.withAlpha((0.12 * 255).toInt()),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFA5D6A7)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Colors.white),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.toLowerCase();
                      _showUserResults = value.trim().isNotEmpty;
                    });
                  },
                ),
              ],
            ),
          ),
          Container(
            color: const Color(0xFFF4F5F7),
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categoryFilters.map((category) {
                        final isSelected = _selectedCategoryFilter == category;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _categoryIcon(category),
                                  size: 15,
                                  color: isSelected
                                      ? Colors.white
                                      : const Color(0xFF1F2937),
                                ),
                                const SizedBox(width: 6),
                                Text(category),
                              ],
                            ),
                            selected: isSelected,
                            onSelected: (_) {
                              setState(() {
                                _selectedCategoryFilter = category;
                              });
                            },
                            selectedColor: const Color(0xFF2563EB),
                            backgroundColor: const Color(0xFFECEFF4),
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF1F2937),
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _showFilterSheet,
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text('Filters'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF111827),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_showUserResults)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
              child: UserSearchResults(searchQuery: _searchQuery),
            ),
          if (_selectedPriceTypeFilter != 'All')
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedPriceTypeFilter = 'All';
                    });
                  },
                  child: const Text('Clear Price Filter'),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: HomeContent(
              searchQuery: _searchQuery,
              categoryFilter: _selectedCategoryFilter == 'All'
                  ? null
                  : _selectedCategoryFilter,
              priceTypeFilter: _selectedPriceTypeFilter == 'All'
                  ? null
                  : _selectedPriceTypeFilter,
              shrinkWrapList: true,
              listPhysics: const NeverScrollableScrollPhysics(),
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Price Type',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    ..._priceTypeFilters.map((value) {
                      final isSelected = _selectedPriceTypeFilter == value;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(value),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle,
                                color: Color(0xFF2563EB))
                            : const Icon(Icons.radio_button_unchecked,
                                color: Color(0xFF9CA3AF)),
                        onTap: () {
                          setModalState(() {
                            _selectedPriceTypeFilter = value;
                          });
                          setState(() {
                            _selectedPriceTypeFilter = value;
                          });
                        },
                      );
                    }),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Apply'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _handleLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout != true) {
      return;
    }

    await FirebaseAuth.instance.signOut();

    if (!mounted) {
      return;
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
      (route) => false,
    );
  }
}

class _ProfileActionAvatar extends StatelessWidget {
  final VoidCallback onTap;

  const _ProfileActionAvatar({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final userId = currentUser?.uid;

    if (userId == null) {
      return IconButton(
        onPressed: onTap,
        icon: const CircleAvatar(
          radius: 14,
          backgroundImage: AssetImage('assets/images/profile_pic.png'),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() as Map<String, dynamic>?;
        final imageUrl = data?['imageUrl'] as String?;

        return IconButton(
          onPressed: onTap,
          icon: CircleAvatar(
            radius: 14,
            backgroundImage: (imageUrl != null && imageUrl.isNotEmpty)
                ? NetworkImage(imageUrl)
                : const AssetImage('assets/images/profile_pic.png')
                    as ImageProvider,
          ),
        );
      },
    );
  }
}

class UserSearchResults extends StatelessWidget {
  final String searchQuery;

  UserSearchResults({required this.searchQuery});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (!snapshot.hasData) {
          return Center(child: CircularProgressIndicator());
        }

        final users = snapshot.data!.docs.where((user) {
          final userData = user.data() as Map<String, dynamic>;
          return (userData['name']?.toString().toLowerCase() ?? '')
              .contains(searchQuery);
        }).toList();

        if (users.isEmpty) {
          return Center(
            child: Text(
              'No users found',
              style: TextStyle(fontSize: 18, color: Colors.brown),
            ),
          );
        }

        return Column(
          children: users.map((userDoc) {
            final user = userDoc.data() as Map<String, dynamic>;

            return ListTile(
              leading: CircleAvatar(
                backgroundImage: user['imageUrl'] != null
                    ? NetworkImage(user['imageUrl'])
                    : const AssetImage('assets/images/profile_pic.png')
                        as ImageProvider,
              ),
              title: Text(
                user['name'] ?? 'Unknown User',
                style: TextStyle(color: Colors.green.shade900),
              ),
              subtitle: Text(user['email'] ?? 'No Email',
                  style: TextStyle(color: Colors.green.shade700)),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => OtherUserProfile(
                      matricId: user['matricId'],
                      name: user['name'],
                    ),
                  ),
                );
              },
            );
          }).toList(),
        );
      },
    );
  }
}
