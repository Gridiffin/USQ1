import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/chatmessagemodels.dart';
import '../profile/otheruserprofile.dart';

class IndividualChatScreen extends StatefulWidget {
  final String chatId;
  final String userName;

  const IndividualChatScreen(
      {super.key, required this.chatId, required this.userName});

  @override
  _IndividualChatScreenState createState() => _IndividualChatScreenState();
}

class _IndividualChatScreenState extends State<IndividualChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<String> _getCurrentUserName() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      return 'Unknown';
    }

    final userDoc =
        await _firestore.collection('users').doc(currentUser.uid).get();
    final userData = userDoc.data();
    final name = (userData?['name'] as String?)?.trim();
    return (name != null && name.isNotEmpty) ? name : 'Unknown';
  }

  Future<Map<String, String?>> _getOtherParticipantInfo() async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      return {'uid': null, 'name': null};
    }

    final chatDoc =
        await _firestore.collection('chats').doc(widget.chatId).get();
    if (!chatDoc.exists) {
      return {'uid': null, 'name': null};
    }

    final participants = chatDoc['participants'] as List<dynamic>;
    final otherUserUid = participants.cast<String?>().firstWhere(
          (uid) => uid != null && uid != currentUid,
          orElse: () => null,
        );

    if (otherUserUid == null) {
      return {'uid': null, 'name': null};
    }

    final userDoc =
        await _firestore.collection('users').doc(otherUserUid).get();
    final userData = userDoc.data();
    final otherUserName =
        (userData?['name'] as String?)?.trim() ?? widget.userName;

    return {
      'uid': otherUserUid,
      'name': otherUserName.isEmpty ? widget.userName : otherUserName,
    };
  }

  Future<void> _showReportUserDialog(BuildContext context) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to submit a report.')),
      );
      return;
    }

    final otherUserInfo = await _getOtherParticipantInfo();
    final reportedUserId = otherUserInfo['uid'];
    final reportedUserName = otherUserInfo['name'] ?? widget.userName;

    if (reportedUserId == null || reportedUserId.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to identify this user.')),
        );
      }
      return;
    }

    final reporterName = await _getCurrentUserName();
    final descriptionController = TextEditingController();
    var selectedType = 'Spam';
    var isSubmitting = false;

    final didSubmit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Report User'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reported user: $reportedUserName',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      decoration: const InputDecoration(
                        labelText: 'Type of report',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        'Spam',
                        'Scam/Fraud',
                        'Harassment',
                        'Impersonation',
                        'Other',
                      ]
                          .map(
                            (type) => DropdownMenuItem<String>(
                              value: type,
                              child: Text(type),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedType = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'Explain why you are reporting this user',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () {
                          Navigator.pop(dialogContext, false);
                        },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final description = descriptionController.text.trim();
                          if (description.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Description is required.')),
                            );
                            return;
                          }

                          setDialogState(() {
                            isSubmitting = true;
                          });

                          try {
                            await _firestore.collection('reports').add({
                              'reportCategory': 'user',
                              'status': 'pending',
                              'reporterId': currentUser.uid,
                              'reporterName': reporterName,
                              'reportedUserId': reportedUserId,
                              'reportedUserName': reportedUserName,
                              'reportType': selectedType,
                              'description': description,
                              'reportedAt': Timestamp.now(),
                            });

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Failed to submit report. Try again.'),
                                ),
                              );
                            }

                            setDialogState(() {
                              isSubmitting = false;
                            });
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Submit'),
                ),
              ],
            );
          },
        );
      },
    );

    if (didSubmit == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report submitted to admin.')),
      );
    }
  }

  void _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final senderUid = _auth.currentUser?.uid ?? '';

    final newMessage = ChatMessage(
      id: '',
      text: _messageController.text.trim(),
      senderUid: senderUid,
      timestamp: DateTime.now(),
    );

    await _firestore
        .collection('chats')
        .doc(widget.chatId)
        .collection('messages')
        .add(newMessage.toJson());
    await _firestore.collection('chats').doc(widget.chatId).update({
      'lastMessage': newMessage.text,
      'timestamp': Timestamp.fromDate(newMessage.timestamp),
    });

    _messageController.clear();
  }

  void _navigateToUserProfile(BuildContext context) async {
    try {
      final chatDoc =
          await _firestore.collection('chats').doc(widget.chatId).get();
      if (chatDoc.exists) {
        final participants = chatDoc['participants'] as List<dynamic>;
        final otherUserUid = participants.firstWhere(
          (uid) => uid != _auth.currentUser?.uid,
          orElse: () => null,
        );

        if (otherUserUid != null) {
          final userDoc =
              await _firestore.collection('users').doc(otherUserUid).get();
          if (userDoc.exists) {
            final userData = userDoc.data() as Map<String, dynamic>;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OtherUserProfile(
                  matricId: userData['matricId'],
                  name: userData['name'],
                ),
              ),
            );
          }
        }
      }
    } catch (e) {
      print("Error navigating to user profile: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserUid = _auth.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        iconTheme: IconThemeData(color: Colors.white),
        title: GestureDetector(
          onTap: () => _navigateToUserProfile(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.userName,
                style:
                    TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              ),
              SizedBox(height: 4),
              Text(
                'Tap here to view profile',
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
        backgroundColor: Color(0xFF43A047),
        actions: [
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            tooltip: 'Report user',
            onPressed: () {
              _showReportUserDialog(context);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder(
              stream: _firestore
                  .collection('chats')
                  .doc(widget.chatId)
                  .collection('messages')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                if (!snapshot.hasData) {
                  return Center(child: CircularProgressIndicator());
                }

                final messages = snapshot.data!.docs.map((doc) {
                  return ChatMessage.fromJson(
                      doc.id, doc.data() as Map<String, dynamic>);
                }).toList();

                return ListView.builder(
                  reverse: true,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return Align(
                      alignment: _getMessageAlignment(message.senderUid),
                      child: Container(
                        margin:
                            EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                        padding: EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: message.senderUid == currentUserUid
                              ? Color(0xFF558B2F)
                              : Colors.grey[300],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          message.text,
                          style: TextStyle(
                            color: message.senderUid == currentUserUid
                                ? Colors.white
                                : Colors.black,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      fillColor: Colors.white,
                      filled: true,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.send, color: Color(0xFF558B2F)),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Alignment _getMessageAlignment(String senderUid) {
    return senderUid == _auth.currentUser?.uid
        ? Alignment.centerRight
        : Alignment.centerLeft;
  }
}
