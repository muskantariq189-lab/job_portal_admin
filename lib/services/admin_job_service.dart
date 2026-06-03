import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminJobService {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get jobsCol => _db.collection('jobs');

  String? get uid => _auth.currentUser?.uid;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchAllJobs() {
    // admin needs both active and inactive
    return jobsCol.orderBy('createdAt', descending: true).snapshots();
  }

  Future<String> createJob(Map<String, dynamic> data) async {
    final doc = await jobsCol.add({
      ...data,
      'createdBy': uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  Future<void> updateJob(String jobId, Map<String, dynamic> data) async {
    await jobsCol.doc(jobId).set({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteJob(String jobId) async {
    await jobsCol.doc(jobId).delete();
  }

  Future<void> toggleActive(String jobId, bool isActive) async {
    await jobsCol.doc(jobId).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
