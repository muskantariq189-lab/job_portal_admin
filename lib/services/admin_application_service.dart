import 'package:cloud_firestore/cloud_firestore.dart';

class AdminApplicationService {
  final _db = FirebaseFirestore.instance;

  // ✅ simplest possible: no index issues
  Stream<QuerySnapshot<Map<String, dynamic>>> watchAllApplications() {
    return _db.collectionGroup('appliedJobs').snapshots();
  }

  Future<void> updateStatus({
    required String uid,
    required String jobId,
    required String status,
  }) async {
    await _db
        .collection('users')
        .doc(uid)
        .collection('appliedJobs')
        .doc(jobId)
        .set({'status': status}, SetOptions(merge: true));
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchJob(String jobId) {
    return _db.collection('jobs').doc(jobId).snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchPortfolioMain(String uid) {
    return _db.collection('users').doc(uid).collection('portfolio').doc('main').snapshots();
  }
}
