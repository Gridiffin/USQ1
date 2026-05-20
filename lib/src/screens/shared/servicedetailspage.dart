import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/servicemodels.dart';
import '../chat/individualchatscreen.dart';

class ServiceDetailsPage extends StatelessWidget {
  final ServiceModel service;

  const ServiceDetailsPage({super.key, required this.service});

  Future<void> _startChat(BuildContext context, String uploaderName) async {
    final FirebaseAuth auth = FirebaseAuth.instance;
    final FirebaseFirestore firestore = FirebaseFirestore.instance;
    final currentUserUid = auth.currentUser?.uid;

    if (currentUserUid == null) {
      print("User not logged in");
      return;
    }

    // Fetch chat ID
    final chatId = _generateChatId(currentUserUid, service.providerId);

    // Check if the chat exists
    final chatRef = firestore.collection('chats').doc(chatId);
    final chatDoc = await chatRef.get();

    if (!chatDoc.exists) {
      // Create the chat if it doesn't exist
      await chatRef.set({
        'participants': [currentUserUid, service.providerId],
        'lastMessage': '',
        'timestamp': Timestamp.now(),
      });
    }

    // Navigate to Individual Chat Screen
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => IndividualChatScreen(
          chatId: chatId,
          userName: uploaderName, // Use uploader's name here
        ),
      ),
    );
  }

  String _generateChatId(String uid1, String uid2) {
    final sortedUids = [uid1, uid2]..sort();
    return sortedUids.join('_');
  }

  @override
  Widget build(BuildContext context) {
    final TextEditingController commentController = TextEditingController();
    final FirebaseFirestore firestore = FirebaseFirestore.instance;
    final FirebaseAuth auth = FirebaseAuth.instance;
    double currentRating = 0;

    Future<String> getUploaderName(String uid) async {
      try {
        final userDoc = await firestore.collection('users').doc(uid).get();
        return userDoc.exists ? userDoc['name'] ?? 'Unknown' : 'Unknown';
      } catch (e) {
        print('Error fetching uploader name: $e');
        return 'Unknown';
      }
    }

    return FutureBuilder<String>(
      future: getUploaderName(service.providerId),
      builder: (context, snapshot) {
        final uploaderName = snapshot.data ?? 'Loading...';

        return Scaffold(
          appBar: AppBar(
            title: Text(
              service.title,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Color(0xFF558B2F),
          ),
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (service.imageUrl.isNotEmpty)
                    Image.network(
                      service.imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                    )
                  else
                    Container(
                      width: double.infinity,
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.green.shade200,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.image,
                        size: 50,
                        color: Colors.green.shade200,
                      ),
                    ),
                  SizedBox(height: 10),
                  Text(
                    service.title,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.brown,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    service.description,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.green.shade900,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Category: ${service.category}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.green.shade900,
                    ),
                  ),
                  Text(
                    'Price: RM ${service.price.toStringAsFixed(2)} (${service.priceType})',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.green.shade900,
                    ),
                  ),
                  if (service.tags.isNotEmpty)
                    Text(
                      'Tags: ${service.tags.join(', ')}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.green.shade200,
                      ),
                    ),
                  SizedBox(height: 5),
                  Text(
                    'Uploaded by: $uploaderName',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.green.shade900,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF558B2F),
                      ),
                      onPressed: snapshot.hasData
                          ? () => _startChat(
                              context, snapshot.data!) // Pass uploaderName here
                          : null,
                      child: Text('Chat'),
                    ),
                  ),
                  SizedBox(height: 20),
                  Divider(),
                  Text(
                    'Comments',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.brown,
                    ),
                  ),
                  SizedBox(height: 10),
                  StreamBuilder<QuerySnapshot>(
                    stream: firestore
                        .collection('services')
                        .doc(service.id)
                        .collection('comments')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Text('No comments yet.',
                            style: TextStyle(color: Colors.green.shade900));
                      }

                      final comments = snapshot.data!.docs;

                      return Column(
                        children: comments.map((commentDoc) {
                          final commentData =
                              commentDoc.data() as Map<String, dynamic>;
                          return ListTile(
                            title: Text(
                              commentData['text'] ?? '',
                              style: TextStyle(color: Colors.green.shade900),
                            ),
                            subtitle: Text(
                              commentData['userId'] ?? 'Anonymous',
                              style: TextStyle(color: Colors.green.shade900),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                  TextField(
                    controller: commentController,
                    decoration: InputDecoration(
                      hintText: 'Add a comment...',
                      suffixIcon: IconButton(
                        icon: Icon(Icons.send, color: Colors.green.shade800),
                        onPressed: () {
                          if (commentController.text.isNotEmpty) {
                            firestore
                                .collection('services')
                                .doc(service.id)
                                .collection('comments')
                                .add({
                              'userId':
                                  auth.currentUser!.uid, // Updated to use UID
                              'text': commentController.text,
                            });
                            commentController.clear();
                          }
                        },
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                  Divider(),
                  Text(
                    'Rate this service',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.brown,
                    ),
                  ),
                  SizedBox(height: 10),
                  StatefulBuilder(
                    builder: (context, setState) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          return IconButton(
                            icon: Icon(
                              Icons.star,
                              color: index < currentRating
                                  ? Colors.yellow
                                  : Colors.grey,
                            ),
                            onPressed: () async {
                              setState(() {
                                currentRating = index + 1;
                              });
                              final userUid =
                                  auth.currentUser!.uid; // Updated to use UID
                              final ratingRef = firestore
                                  .collection('services')
                                  .doc(service.id)
                                  .collection('ratings')
                                  .doc(userUid);

                              await ratingRef.set({'rating': index + 1});
                            },
                          );
                        }),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
