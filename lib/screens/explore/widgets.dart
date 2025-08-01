import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Stream<List<Map<String, dynamic>>> searchUsersStream(String query) {
  final currentUid = FirebaseAuth.instance.currentUser!.uid;

  if (query.trim().isEmpty) return Stream.value([]);

  final normalizedQuery = query.toLowerCase();

  return FirebaseFirestore.instance
      .collection('users')
      .where('username_lower', isGreaterThanOrEqualTo: normalizedQuery)
      .where('username_lower', isLessThanOrEqualTo: '$normalizedQuery\uf8ff')
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs
                .map((doc) => doc.data())
                .where((user) => user['uid'] != currentUid) // Filter locally
                .toList(),
      );
}
