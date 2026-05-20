import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'individualchatscreen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';

  Future<Map<String, dynamic>?> _fetchUserDetails(String uid) async {
    try {
      final userDoc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (userDoc.exists) {
        return userDoc.data();
      }
    } catch (e) {
      print("Error fetching user details: $e");
    }
    return null;
  }

  String _generateChatId(String uid1, String uid2) {
    final sortedUids = [uid1, uid2]..sort();
    return sortedUids.join('_');
  }

  Future<void> _startChatWithUser(
    BuildContext context,
    String otherUserUid,
    String otherUserName,
  ) async {
    final currentUserUid = _auth.currentUser?.uid;
    if (currentUserUid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to start a chat.')),
      );
      return;
    }

    final chatId = _generateChatId(currentUserUid, otherUserUid);
    final chatRef = _firestore.collection('chats').doc(chatId);
    final chatDoc = await chatRef.get();

    if (!chatDoc.exists) {
      await chatRef.set({
        'participants': [currentUserUid, otherUserUid],
        'lastMessage': '',
        'timestamp': Timestamp.now(),
      });
    }

    if (!context.mounted) {
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => IndividualChatScreen(
          chatId: chatId,
          userName: otherUserName,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserUid = _auth.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        iconTheme: IconThemeData(color: Colors.white),
        title: Text(
          'Chats',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Color(0xFF43A047),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.trim().toLowerCase();
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search users to start a chat',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Tap a user to start chatting',
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('users').snapshots(),
              builder: (context, AsyncSnapshot<QuerySnapshot> userSnapshot) {
                if (!userSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final users = userSnapshot.data!.docs
                    .where((doc) => doc.id != currentUserUid)
                    .where((doc) {
                  if (_searchQuery.isEmpty) {
                    return false;
                  }

                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? '').toString().toLowerCase();
                  final matricId =
                      (data['matricId'] ?? '').toString().toLowerCase();
                  final email = (data['email'] ?? '').toString().toLowerCase();

                  return name.contains(_searchQuery) ||
                      matricId.contains(_searchQuery) ||
                      email.contains(_searchQuery);
                }).toList();

                return Column(
                  children: [
                    if (_searchQuery.isNotEmpty)
                      Expanded(
                        child: users.isEmpty
                            ? Center(
                                child: Text(
                                  'No users found.',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[700],
                                  ),
                                ),
                              )
                            : ListView.builder(
                                itemCount: users.length,
                                itemBuilder: (context, index) {
                                  final userDoc = users[index];
                                  final userData =
                                      userDoc.data() as Map<String, dynamic>;
                                  final profileImage = userData['imageUrl'];
                                  final userName =
                                      userData['name'] ?? 'Unknown User';

                                  return Card(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundImage: profileImage != null
                                            ? NetworkImage(profileImage)
                                            : const AssetImage(
                                                    'assets/images/profile_pic.png')
                                                as ImageProvider,
                                        radius: 24,
                                      ),
                                      title: Text(
                                        userName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      subtitle: Text(
                                        userData['matricId'] ??
                                            userData['email'] ??
                                            'Tap to start a chat',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      trailing: const Icon(Icons.chat_bubble),
                                      onTap: () {
                                        _startChatWithUser(
                                          context,
                                          userDoc.id,
                                          userName,
                                        );
                                      },
                                    ),
                                  );
                                },
                              ),
                      )
                    else
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: _firestore
                              .collection('chats')
                              .where('participants',
                                  arrayContains: currentUserUid)
                              .snapshots(),
                          builder:
                              (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                            if (!snapshot.hasData) {
                              return const Center(
                                  child: CircularProgressIndicator());
                            }

                            final chats = snapshot.data!.docs;
                            if (chats.isEmpty) {
                              return Center(
                                child: Text(
                                  'No chats available',
                                  style: TextStyle(
                                      fontSize: 18, color: Colors.grey),
                                ),
                              );
                            }

                            return ListView.builder(
                              itemCount: chats.length,
                              itemBuilder: (context, index) {
                                final chat = chats[index];
                                final participants =
                                    chat['participants'] as List<dynamic>?;

                                final otherParticipantUid =
                                    participants?.firstWhere(
                                  (id) => id != currentUserUid,
                                  orElse: () => null,
                                );

                                if (otherParticipantUid == null) {
                                  return const ListTile(
                                    title: Text('Unknown User'),
                                    subtitle: Text('User details not found'),
                                  );
                                }

                                return FutureBuilder<Map<String, dynamic>?>(
                                  future:
                                      _fetchUserDetails(otherParticipantUid),
                                  builder: (context,
                                      AsyncSnapshot<Map<String, dynamic>?>
                                          userSnapshot) {
                                    if (userSnapshot.connectionState ==
                                        ConnectionState.waiting) {
                                      return const ListTile(
                                          title: Text('Loading...'));
                                    }

                                    if (!userSnapshot.hasData ||
                                        userSnapshot.data == null) {
                                      return const ListTile(
                                        title: Text('Unknown User'),
                                        subtitle:
                                            Text('User details not found'),
                                      );
                                    }

                                    final userData = userSnapshot.data!;
                                    final profileImage = userData['imageUrl'];
                                    final userName =
                                        userData['name'] ?? 'Name not found';

                                    return Card(
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 5),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: ListTile(
                                        leading: CircleAvatar(
                                          backgroundImage: profileImage != null
                                              ? NetworkImage(profileImage)
                                              : const AssetImage(
                                                      'assets/images/profile_pic.png')
                                                  as ImageProvider,
                                          radius: 25,
                                        ),
                                        title: Text(
                                          userName,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold),
                                        ),
                                        subtitle: Text(
                                          chat['lastMessage'] ??
                                              'No messages yet',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              color: Colors.grey[600]),
                                        ),
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  IndividualChatScreen(
                                                chatId: chat.id,
                                                userName: userName,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    );
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}


