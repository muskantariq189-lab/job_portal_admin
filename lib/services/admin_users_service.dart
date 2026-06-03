import 'package:cloud_firestore/cloud_firestore.dart';

class AdminUsersService {
  final _db = FirebaseFirestore.instance;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchUsers() {
    // ✅ no orderBy => avoids index issues
    return _db.collection('users').snapshots();
  }

  Future<int> countAppliedJobs(String uid) async {
    final snap = await _db.collection('users').doc(uid).collection('appliedJobs').get();
    return snap.size;
  }

  Future<int> countSavedJobs(String uid) async {
    final snap = await _db.collection('users').doc(uid).collection('savedJobs').get();
    return snap.size;
  }

  Future<Map<String, dynamic>?> getPortfolioMain(String uid) async {
    final doc = await _db.collection('users').doc(uid).collection('portfolio').doc('main').get();
    if (!doc.exists) return null;
    final data = doc.data();
    if (data == null || data.isEmpty) return null;
    return data;
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> getUser(String uid) {
    return _db.collection('users').doc(uid).get();
  }
}
