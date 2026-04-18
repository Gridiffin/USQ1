import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../profile/otheruserprofile.dart';
import '../../services/admin_user_deletion_service.dart';

class UserListPage extends StatelessWidget {
  const UserListPage({super.key});

  Future<void> _deleteUserWithRelatedData(
    BuildContext context,
    QueryDocumentSnapshot<Object?> userDoc,
    Map<String, dynamic> user,
  ) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      await AdminUserDeletionService().deleteUserAndRelatedData(
        userId: userDoc.id,
        email: user['email'] as String?,
      );

      messenger.showSnackBar(
        SnackBar(content: Text('${user['name']} deleted with related data.')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Failed to delete user completely: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User List'),
        backgroundColor: const Color(0xFF558B2F),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No users found.'));
          }

          final users = snapshot.data!.docs;

          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final userDoc = users[index];
              final user = userDoc.data() as Map<String, dynamic>;
              return ListTile(
                leading: CircleAvatar(
                  backgroundImage: user['imageUrl'] != null
                      ? NetworkImage(user['imageUrl'])
                      : null,
                  child: user['imageUrl'] == null
                      ? const Icon(Icons.person)
                      : null,
                ),
                title: Text(user['name'] ?? 'No Name'),
                subtitle: Text(user['email'] ?? 'No Email'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => OtherUserProfile(
                        matricId: user['matricId'] ?? '',
                        name: user['name'] ?? 'No Name',
                      ),
                    ),
                  );
                },
                trailing: IconButton(
                  icon: Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text('Delete User'),
                        content:
                            Text('Are you sure you want to delete this user?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: Text('Delete'),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      if (!context.mounted) return;
                      await _deleteUserWithRelatedData(context, userDoc, user);
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}


