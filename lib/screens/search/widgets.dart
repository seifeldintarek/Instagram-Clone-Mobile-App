import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:rxdart/rxdart.dart';

Stream<List<Map<String, dynamic>>> searchUsersStream(String query) {
  final currentUid = FirebaseAuth.instance.currentUser!.uid;

  if (query.trim().isEmpty) {
    return Stream.value([]);
  }

  final normalizedQuery = query.toLowerCase();

  final usernameStream =
      FirebaseFirestore.instance
          .collection('users')
          .where('username_lower', isGreaterThanOrEqualTo: normalizedQuery)
          .where(
            'username_lower',
            isLessThanOrEqualTo: '$normalizedQuery\uf8ff',
          )
          .snapshots();

  final nameStream =
      FirebaseFirestore.instance
          .collection('users')
          .where('name_lower', isGreaterThanOrEqualTo: normalizedQuery)
          .where('name_lower', isLessThanOrEqualTo: '$normalizedQuery\uf8ff')
          .snapshots();

  return CombineLatestStream.combine2(usernameStream, nameStream, (
    QuerySnapshot usernameSnap,
    QuerySnapshot nameSnap,
  ) {
    final allDocs = [...usernameSnap.docs, ...nameSnap.docs];

    final Map<String, Map<String, dynamic>> merged = {};

    for (var doc in allDocs) {
      final data = doc.data();
      if (data != null) {
        final userMap = data as Map<String, dynamic>;
        final uid = userMap['uid'];
        if (uid != null) {
          merged[uid] = userMap;
        }
      }
    }

    return merged.values.where((user) => user['uid'] != currentUid).toList();
  });
}
