import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminSettingsService {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String get uid => _auth.currentUser!.uid;

  DocumentReference<Map<String, dynamic>> get settingsDoc =>
      _db.collection('adminConfig').doc('settings');

  DocumentReference<Map<String, dynamic>> get myProfileDoc =>
      _db.collection('users').doc(uid);

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchSettings() {
    return settingsDoc.snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchMyProfile() {
    return myProfileDoc.snapshots();
  }

  Future<void> saveProfile({
    required String name,
    required String phone,
    String? photoUrl,
  }) async {
    await myProfileDoc.set({
      'name': name.trim(),
      'phone': phone.trim(),
      if (photoUrl != null) 'photoUrl': photoUrl.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveSettings(Map<String, dynamic> data) async {
    await settingsDoc.set({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': uid,
    }, SetOptions(merge: true));
  }

  Future<void> sendPasswordReset() async {
    final email = _auth.currentUser?.email;
    if (email == null) throw Exception('No email found for this account');
    await _auth.sendPasswordResetEmail(email: email);
  }
}
