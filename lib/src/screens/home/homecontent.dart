import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/servicemodels.dart';
import 'servicetile.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../chat/individualchatscreen.dart';

class HomeContent extends StatelessWidget {
  final String? searchQuery;
  final String? categoryFilter;
  final String? priceTypeFilter;
  final bool shrinkWrapList;
  final ScrollPhysics? listPhysics;

  HomeContent({
    this.searchQuery,
    this.categoryFilter,
    this.priceTypeFilter,
    this.shrinkWrapList = false,
    this.listPhysics,
  });

  Future<String> _getCurrentUserName() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return 'Unknown';
    }

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .get();
    final userData = userDoc.data() as Map<String, dynamic>?;
    final name = (userData?['name'] as String?)?.trim();
    return (name != null && name.isNotEmpty) ? name : 'Unknown';
  }

  Future<void> _showReportListingDialog(
      BuildContext context, ServiceModel service) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to submit a report.')),
      );
      return;
    }

    final reporterName = await _getCurrentUserName();
    final descriptionController = TextEditingController();
    var selectedType = 'Inappropriate Content';
    var isSubmitting = false;

    final didSubmit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Report Listing'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reported listing: ${service.title}',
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
                        'Inappropriate Content',
                        'Scam/Fraud',
                        'Misleading Information',
                        'Harassment',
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
                        hintText: 'Explain why you are reporting this listing',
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
                            await FirebaseFirestore.instance
                                .collection('reports')
                                .add({
                              'reportCategory': 'listing',
                              'status': 'pending',
                              'reporterId': currentUser.uid,
                              'reporterName': reporterName,
                              'reportedListingId': service.id,
                              'reportedListingTitle': service.title,
                              'reportedUserId': service.providerId,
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

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white, // Set background to white
      child: StreamBuilder(
        stream: FirebaseFirestore.instance.collection('services').snapshots(),
        builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
          if (!snapshot.hasData) {
            return Center(child: CircularProgressIndicator());
          }

          final services = snapshot.data!.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return {
              'status': ((data['status'] as String?) ?? 'active').toLowerCase(),
              'service': ServiceModel.fromJson(data),
            };
          }).where((entry) {
            return entry['status'] != 'inactive';
          }).map((entry) {
            return entry['service'] as ServiceModel;
          }).toList();

          final filteredServices = services.where((service) {
            final queryLower = searchQuery?.toLowerCase() ?? '';
            final hasCategoryFilter =
                categoryFilter != null && categoryFilter!.isNotEmpty;
            final hasPriceTypeFilter =
                priceTypeFilter != null && priceTypeFilter!.isNotEmpty;

            if (hasCategoryFilter && service.category != categoryFilter) {
              return false;
            }

            if (hasPriceTypeFilter && service.priceType != priceTypeFilter) {
              return false;
            }

            if (queryLower.isEmpty) {
              return true;
            }

            final searchableText = [
              service.title,
              service.description,
              service.category,
              service.priceType,
              ...service.tags,
            ].join(' ').toLowerCase();

            return searchableText.contains(queryLower);
          }).toList();

          if (filteredServices.isEmpty) {
            return Center(
              child: Text(
                'No services found',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.brown,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            shrinkWrap: shrinkWrapList,
            physics: listPhysics,
            itemCount: filteredServices.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final service = filteredServices[index];
              return GestureDetector(
                onTap: () {
                  _showServiceDetails(context, service);
                },
                child: ServiceTile(service: service),
              );
            },
          );
        },
      ),
    );
  }

  void _showServiceDetails(BuildContext context, ServiceModel service) {
    final TextEditingController _commentController = TextEditingController();
    final FirebaseFirestore _firestore = FirebaseFirestore.instance;
    final FirebaseAuth _auth = FirebaseAuth.instance;
    double _currentRating = 0;

    Future<String> _getUploaderName(String uid) async {
      try {
        final userDoc = await _firestore.collection('users').doc(uid).get();
        return userDoc.exists ? userDoc['name'] ?? 'Unknown' : 'Unknown';
      } catch (e) {
        print('Error fetching uploader name: $e');
        return 'Unknown';
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.green.shade100,
      builder: (context) {
        return FutureBuilder<String>(
          future: _getUploaderName(service.providerId),
          builder: (context, snapshot) {
            final uploaderName = snapshot.data ?? 'Loading...';

            return Container(
              padding: EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (service.imageUrl.isNotEmpty)
                      Image.network(
                        service.imageUrl,
                        width: double.infinity,
                        fit: BoxFit.cover,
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
                      style:
                          TextStyle(fontSize: 16, color: Colors.green.shade900),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Category: ${service.category}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.green.shade700,
                      ),
                    ),
                    Text(
                      'Price: RM ${service.price.toStringAsFixed(2)} (${service.priceType})',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.green.shade700,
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
                        color: Colors.green.shade700,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              _showReportListingDialog(context, service);
                            },
                            icon: const Icon(Icons.flag_outlined,
                                color: Colors.red),
                            label: const Text(
                              'Report',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade100,
                            ),
                            onPressed: snapshot.hasData
                                ? () async {
                                    final currentUserUid =
                                        _auth.currentUser?.uid;

                                    if (currentUserUid == null) {
                                      print("User not logged in");
                                      return;
                                    }

                                    // Fetch chat ID
                                    final chatId = _generateChatId(
                                        currentUserUid, service.providerId);

                                    // Check if the chat exists
                                    final chatRef = _firestore
                                        .collection('chats')
                                        .doc(chatId);
                                    final chatDoc = await chatRef.get();

                                    if (!chatDoc.exists) {
                                      // Create the chat if it doesn't exist
                                      await chatRef.set({
                                        'participants': [
                                          currentUserUid,
                                          service.providerId
                                        ],
                                        'lastMessage': '',
                                        'timestamp': Timestamp.now(),
                                      });
                                    }

                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            IndividualChatScreen(
                                          chatId: chatId,
                                          userName: uploaderName,
                                        ),
                                      ),
                                    );
                                  }
                                : null,
                            child: Text('Chat'),
                          ),
                        ],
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
                      stream: _firestore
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
                      controller: _commentController,
                      decoration: InputDecoration(
                        hintText: 'Add a comment...',
                        suffixIcon: IconButton(
                          icon: Icon(Icons.send, color: Colors.green.shade800),
                          onPressed: () {
                            if (_commentController.text.isNotEmpty) {
                              _firestore
                                  .collection('services')
                                  .doc(service.id)
                                  .collection('comments')
                                  .add({
                                'userId':
                                    _auth.currentUser!.email ?? 'Anonymous',
                                'text': _commentController.text,
                              });
                              _commentController.clear();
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
                                color: index < _currentRating
                                    ? Colors.yellow
                                    : Colors.grey,
                              ),
                              onPressed: () async {
                                setState(() {
                                  _currentRating = index + 1;
                                });
                                final userEmail = _auth.currentUser!.email;
                                final ratingRef = _firestore
                                    .collection('services')
                                    .doc(service.id)
                                    .collection('ratings')
                                    .doc(userEmail);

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
            );
          },
        );
      },
    );
  }

  String _generateChatId(String uid1, String uid2) {
    final sortedUids = [uid1, uid2]..sort();
    return sortedUids.join('_');
  }
}
