import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/servicemodels.dart';

class ServiceTile extends StatefulWidget {
  final ServiceModel service;

  const ServiceTile({super.key, required this.service});

  @override
  _ServiceTileState createState() => _ServiceTileState();
}

class _ServiceTileState extends State<ServiceTile> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> _toggleLove() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return;
    }

    final userFavoritesRef = _firestore
        .collection('favorites')
        .doc(userId)
        .collection('userFavorites')
        .doc(widget.service.id);

    final docSnapshot = await userFavoritesRef.get();

    if (docSnapshot.exists) {
      await userFavoritesRef.delete();
    } else {
      await userFavoritesRef.set(widget.service.toJson());
    }
  }

  Stream<_RatingSummary> _ratingSummaryStream() {
    return _firestore
        .collection('services')
        .doc(widget.service.id)
        .collection('ratings')
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) {
        return const _RatingSummary(average: 0.0, count: 0);
      }

      final ratings = snapshot.docs.map((doc) => doc['rating'] as int).toList();
      final averageRating = ratings.reduce((a, b) => a + b) / ratings.length;
      return _RatingSummary(average: averageRating, count: ratings.length);
    });
  }

  Future<Map<String, String>> _providerInfoFuture() async {
    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(widget.service.providerId)
          .get();
      final data = userDoc.data();

      return {
        'name': (data?['name'] ?? 'Unknown Provider').toString(),
        'imageUrl': (data?['imageUrl'] ?? '').toString(),
      };
    } catch (_) {
      return {
        'name': 'Unknown Provider',
        'imageUrl': '',
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, String>>(
      future: _providerInfoFuture(),
      builder: (context, providerSnapshot) {
        final providerName =
            providerSnapshot.data?['name'] ?? 'Unknown Provider';
        final providerImageUrl = providerSnapshot.data?['imageUrl'] ?? '';
        final currentUserId = _auth.currentUser?.uid;

        return StreamBuilder<_RatingSummary>(
          stream: _ratingSummaryStream(),
          builder: (context, ratingSnapshot) {
            final summary = ratingSnapshot.data ??
                const _RatingSummary(average: 0.0, count: 0);

            return Card(
              margin: EdgeInsets.zero,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(14)),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: widget.service.imageUrl.isNotEmpty
                              ? Image.network(
                                  widget.service.imageUrl,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                )
                              : Container(
                                  color: Colors.green.shade100,
                                  child: Icon(
                                    Icons.image,
                                    size: 48,
                                    color: Colors.green.shade700,
                                  ),
                                ),
                        ),
                      ),
                      if (currentUserId != null)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            decoration: BoxDecoration(
                              color:
                                  Colors.white.withAlpha((0.9 * 255).toInt()),
                              shape: BoxShape.circle,
                            ),
                            child: StreamBuilder<DocumentSnapshot>(
                              stream: _firestore
                                  .collection('favorites')
                                  .doc(currentUserId)
                                  .collection('userFavorites')
                                  .doc(widget.service.id)
                                  .snapshots(),
                              builder: (context, favoriteSnapshot) {
                                final isLoved = favoriteSnapshot.hasData &&
                                    favoriteSnapshot.data!.exists;

                                return IconButton(
                                  icon: Icon(
                                    isLoved
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color:
                                        isLoved ? Colors.red : Colors.black87,
                                  ),
                                  onPressed: _toggleLove,
                                );
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.service.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.service.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF4B5563),
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 15,
                              backgroundImage: providerImageUrl.isNotEmpty
                                  ? NetworkImage(providerImageUrl)
                                  : const AssetImage(
                                          'assets/images/profile_pic.png')
                                      as ImageProvider,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                providerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF374151),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.star,
                                size: 16, color: Colors.amber.shade700),
                            const SizedBox(width: 4),
                            Text(
                              '${summary.average.toStringAsFixed(1)} (${summary.count})',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF4B5563),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'RM ${widget.service.price.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2563EB),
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
          },
        );
      },
    );
  }
}

class _RatingSummary {
  final double average;
  final int count;

  const _RatingSummary({required this.average, required this.count});
}
