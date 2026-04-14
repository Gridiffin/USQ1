import 'package:cloud_firestore/cloud_firestore.dart';

class AdminUserDeletionService {
  AdminUserDeletionService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<void> deleteUserAndRelatedData({
    required String userId,
    String? email,
  }) async {
    await _deleteServicesOwnedByUser(userId);
    await _deleteChatsForUser(userId);
    await _deleteUserFavorites(userId);
    await _deleteFavoritesPointingToUserServices(userId);
    await _deleteCommentsWrittenByUser(userId: userId, email: email);
    await _deleteRatingsWrittenByUser(userId: userId, email: email);

    await _firestore.collection('admins').doc(userId).delete();
    await _firestore.collection('users').doc(userId).delete();
  }

  Future<void> _deleteServicesOwnedByUser(String userId) async {
    final serviceSnapshot = await _firestore
        .collection('services')
        .where('providerId', isEqualTo: userId)
        .get();

    for (final serviceDoc in serviceSnapshot.docs) {
      await _deleteSubcollection(serviceDoc.reference.collection('comments'));
      await _deleteSubcollection(serviceDoc.reference.collection('ratings'));
      await serviceDoc.reference.delete();
    }
  }

  Future<void> _deleteChatsForUser(String userId) async {
    final chatsSnapshot = await _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .get();

    for (final chatDoc in chatsSnapshot.docs) {
      await _deleteSubcollection(chatDoc.reference.collection('messages'));
      await chatDoc.reference.delete();
    }
  }

  Future<void> _deleteUserFavorites(String userId) async {
    final userFavoritesRef = _firestore
        .collection('favorites')
        .doc(userId)
        .collection('userFavorites');
    await _deleteSubcollection(userFavoritesRef);
    await _firestore.collection('favorites').doc(userId).delete();
  }

  Future<void> _deleteFavoritesPointingToUserServices(String userId) async {
    final favoritesOwners = await _firestore.collection('favorites').get();

    for (final ownerDoc in favoritesOwners.docs) {
      final userFavorites =
          await ownerDoc.reference.collection('userFavorites').get();

      if (userFavorites.docs.isEmpty) {
        continue;
      }

      final batch = _firestore.batch();
      var hasDeletes = false;

      for (final favoriteDoc in userFavorites.docs) {
        final data = favoriteDoc.data();
        if (data['providerId'] == userId) {
          batch.delete(favoriteDoc.reference);
          hasDeletes = true;
        }
      }

      if (hasDeletes) {
        await batch.commit();
      }
    }
  }

  Future<void> _deleteCommentsWrittenByUser({
    required String userId,
    String? email,
  }) async {
    final userIdentifiers = <String>{userId};
    if (email != null && email.isNotEmpty) {
      userIdentifiers.add(email);
    }

    await _deleteUserOwnedDocsFromServiceSubcollections(
      subcollectionName: 'comments',
      shouldDelete: (data, docId) {
        final owner = data['userId'];
        return owner is String && userIdentifiers.contains(owner);
      },
    );
  }

  Future<void> _deleteRatingsWrittenByUser({
    required String userId,
    String? email,
  }) async {
    final userIdentifiers = <String>{userId};
    if (email != null && email.isNotEmpty) {
      userIdentifiers.add(email);
    }

    await _deleteUserOwnedDocsFromServiceSubcollections(
      subcollectionName: 'ratings',
      shouldDelete: (data, docId) => userIdentifiers.contains(docId),
    );
  }

  Future<void> _deleteUserOwnedDocsFromServiceSubcollections({
    required String subcollectionName,
    required bool Function(Map<String, dynamic> data, String docId)
        shouldDelete,
  }) async {
    final services = await _firestore.collection('services').get();

    for (final serviceDoc in services.docs) {
      final subcollection =
          await serviceDoc.reference.collection(subcollectionName).get();

      if (subcollection.docs.isEmpty) {
        continue;
      }

      final batch = _firestore.batch();
      var hasDeletes = false;

      for (final doc in subcollection.docs) {
        final data = doc.data();
        if (shouldDelete(data, doc.id)) {
          batch.delete(doc.reference);
          hasDeletes = true;
        }
      }

      if (hasDeletes) {
        await batch.commit();
      }
    }
  }

  Future<void> _deleteSubcollection(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    await _deleteQueryResults(collection);
  }

  Future<void> _deleteQueryResults(Query<Map<String, dynamic>> query) async {
    while (true) {
      final snapshot = await query.limit(200).get();
      if (snapshot.docs.isEmpty) {
        break;
      }

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }
}
