import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'uploadservice.dart';
import 'settings.dart';
import '../auth/loginscreen.dart';
import 'changepassword.dart';
import '../shared/servicedetailspage.dart';
import '../../models/servicemodels.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  _ProfilePageState createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String userName = 'Explorer';
  String? userProfileImage;

  Future<_UserStatistics> _fetchUserStatistics(String userId) async {
    if (userId.isEmpty) {
      return const _UserStatistics(
        activeListings: 0,
        totalReviews: 0,
        averageRating: 0,
      );
    }

    final servicesSnapshot = await FirebaseFirestore.instance
        .collection('services')
        .where('providerId', isEqualTo: userId)
        .get();

    final activeListings = servicesSnapshot.docs.length;
    var totalReviews = 0;
    var totalRatingValue = 0.0;

    for (final serviceDoc in servicesSnapshot.docs) {
      final ratingsSnapshot =
          await serviceDoc.reference.collection('ratings').get();
      totalReviews += ratingsSnapshot.docs.length;

      for (final ratingDoc in ratingsSnapshot.docs) {
        totalRatingValue +=
            (ratingDoc.data()['rating'] as num?)?.toDouble() ?? 0.0;
      }
    }

    final averageRating =
        totalReviews == 0 ? 0.0 : totalRatingValue / totalReviews;

    return _UserStatistics(
      activeListings: activeListings,
      totalReviews: totalReviews,
      averageRating: averageRating,
    );
  }

  Stream<QuerySnapshot> _fetchUserServices(String userId) {
    return FirebaseFirestore.instance
        .collection('services')
        .where('providerId', isEqualTo: userId)
        .snapshots();
  }

  Stream<double> _averageRatingStream(String serviceId) {
    return FirebaseFirestore.instance
        .collection('services')
        .doc(serviceId)
        .collection('ratings')
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return 0.0;
      final ratings = snapshot.docs.map((doc) => doc['rating'] as int).toList();
      final averageRating = ratings.reduce((a, b) => a + b) / ratings.length;
      return averageRating;
    });
  }

  Future<void> _deleteService(String serviceId) async {
    try {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Delete Listing'),
          content: const Text('Are you sure you want to delete this listing?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      );

      if (confirm != true) {
        return;
      }

      await FirebaseFirestore.instance
          .collection('services')
          .doc(serviceId)
          .delete();

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Service deleted successfully!')),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete service: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      body: FutureBuilder<DocumentSnapshot>(
        future:
            FirebaseFirestore.instance.collection('users').doc(user?.uid).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return Center(child: Text('No user data found.'));
          }

          final userData = snapshot.data!.data() as Map<String, dynamic>;
          userName = userData['name'] ?? 'Explorer';
          userProfileImage = userData['imageUrl'];
          final String userId = user?.uid ?? '';

          return SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  color: const Color(0xFF43A047),
                  padding: EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundImage: userProfileImage != null
                            ? NetworkImage(userProfileImage!)
                            : AssetImage('assets/images/profile_pic.png')
                                as ImageProvider,
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              user?.email ?? 'No Email',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(20.0),
                      topRight: Radius.circular(20.0),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStatisticsSection(userId),
                      SizedBox(height: 20),
                      Text(
                        'Account Actions',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                      SizedBox(height: 15),
                      _buildLeftAlignedButton(
                        context,
                        'Change Password',
                        Icons.lock,
                        () {
                          _navigateToChangePassword(context);
                        },
                      ),
                      SizedBox(height: 10),
                      _buildLeftAlignedButton(
                        context,
                        'Settings',
                        Icons.settings,
                        () {
                          _navigateToSettings(context);
                        },
                      ),
                      SizedBox(height: 10),
                      _buildLeftAlignedButton(
                        context,
                        'Create New Listing',
                        Icons.upload,
                        () {
                          _navigateToUploadService(context);
                        },
                      ),
                      SizedBox(height: 20),
                      _buildLogoutButton(context),
                      SizedBox(height: 20),
                      Text(
                        'Listings Uploaded by You',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                      SizedBox(height: 10),
                      StreamBuilder<QuerySnapshot>(
                        stream: _fetchUserServices(userId),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return Center(child: CircularProgressIndicator());
                          }

                          final services = snapshot.data!.docs;

                          if (services.isEmpty) {
                            return Center(
                              child: Text(
                                'No services uploaded yet.',
                                style:
                                    TextStyle(fontSize: 16, color: Colors.grey),
                              ),
                            );
                          }

                          return ListView.builder(
                            physics: NeverScrollableScrollPhysics(),
                            shrinkWrap: true,
                            itemCount: services.length,
                            itemBuilder: (context, index) {
                              final serviceData = services[index].data()
                                  as Map<String, dynamic>;
                              final serviceId = services[index].id;
                              final service =
                                  ServiceModel.fromJson(serviceData);

                              return StreamBuilder<double>(
                                stream: _averageRatingStream(serviceId),
                                builder: (context, ratingSnapshot) {
                                  final averageRating =
                                      ratingSnapshot.data ?? 0.0;
                                  return Card(
                                    margin: EdgeInsets.symmetric(vertical: 8),
                                    child: ListTile(
                                      leading: service.imageUrl.isNotEmpty
                                          ? Image.network(
                                              service.imageUrl,
                                              width: 50,
                                              height: 50,
                                              fit: BoxFit.cover,
                                            )
                                          : Icon(Icons.image,
                                              size: 50, color: Colors.grey),
                                      title: Text(
                                        service.title.isNotEmpty
                                            ? service.title
                                            : 'Untitled',
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold),
                                      ),
                                      subtitle: Text(
                                        averageRating > 0
                                            ? 'Rating: ${averageRating.toStringAsFixed(1)}'
                                            : 'No ratings yet',
                                        style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.black87),
                                      ),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                ServiceDetailsPage(
                                                    service: service),
                                          ),
                                        );
                                      },
                                      trailing: SizedBox(
                                        width: 100,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            IconButton(
                                              icon: Icon(Icons.edit,
                                                  color: Colors.blue),
                                              onPressed: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) =>
                                                        UploadServicePage(
                                                      serviceId: serviceId,
                                                      existingService:
                                                          serviceData,
                                                    ),
                                                  ),
                                                ).then((result) {
                                                  if (result == true) {
                                                    setState(() {});
                                                  }
                                                });
                                              },
                                            ),
                                            IconButton(
                                              icon: Icon(Icons.delete,
                                                  color: Colors.red),
                                              onPressed: () {
                                                _deleteService(serviceId);
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLeftAlignedButton(
      BuildContext context, String label, IconData icon, VoidCallback onPressed,
      {Color backgroundColor = const Color(0xFF43A047)}) {
    return Align(
      alignment: Alignment.centerLeft,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white),
        label: Text(
          label,
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          padding: EdgeInsets.symmetric(vertical: 14.0, horizontal: 10.0),
          alignment: Alignment.centerLeft,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8.0),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () {
        _handleLogout(context);
      },
      icon: Icon(Icons.logout, color: Colors.white),
      label: Text(
        'Logout',
        style: TextStyle(color: Colors.white, fontSize: 16),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.redAccent,
        padding: EdgeInsets.symmetric(vertical: 14.0, horizontal: 10.0),
        alignment: Alignment.centerLeft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.0),
        ),
      ),
    );
  }

  void _navigateToUploadService(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UploadServicePage(),
      ),
    );
  }

  Future<void> _navigateToSettings(BuildContext context) async {
    final User? user = FirebaseAuth.instance.currentUser;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsPage(
          user: user,
          currentName: userName,
        ),
      ),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      if (result is Map<String, dynamic>) {
        final updatedName = result['name'] as String?;
        if (updatedName != null && updatedName.isNotEmpty) {
          userName = updatedName;
        }
      }
    });
  }

  void _navigateToChangePassword(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChangePasswordPage(),
      ),
    );
  }

  void _handleLogout(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Logged out successfully')),
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => LoginScreen(),
      ),
    );
  }

  Widget _buildStatisticsSection(String userId) {
    return FutureBuilder<_UserStatistics>(
      future: _fetchUserStatistics(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final stats = snapshot.data ??
            const _UserStatistics(
              activeListings: 0,
              totalReviews: 0,
              averageRating: 0,
            );

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'My Statistic',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              _buildStatisticTile(
                value: '${stats.activeListings}',
                label: 'Active Listings',
                valueColor: const Color(0xFF0D6EFD),
                backgroundColor: const Color(0xFFE7ECF5),
              ),
              const SizedBox(height: 12),
              _buildStatisticTile(
                value: '${stats.totalReviews}',
                label: 'Total Reviews',
                valueColor: const Color(0xFF009846),
                backgroundColor: const Color(0xFFE4F0E9),
              ),
              const SizedBox(height: 12),
              _buildStatisticTile(
                value: '${stats.averageRating.toStringAsFixed(1)}\u2b50',
                label: 'Average Rating',
                valueColor: const Color(0xFF7B1FA2),
                backgroundColor: const Color(0xFFECE6F3),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatisticTile({
    required String value,
    required String label,
    required Color valueColor,
    required Color backgroundColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF374151),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserStatistics {
  final int activeListings;
  final int totalReviews;
  final double averageRating;

  const _UserStatistics({
    required this.activeListings,
    required this.totalReviews,
    required this.averageRating,
  });
}
