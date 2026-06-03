import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminAccessService {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Future<bool> isAdmin() async {
    final u = _auth.currentUser;
    if (u == null) return false;

    final email = u.email?.trim().toLowerCase();
    if (email == null || email.isEmpty) return false;

    final doc = await _db.collection('admin_allowlist').doc(email).get();
    if (!doc.exists) return false;

    final data = doc.data() ?? {};
    return data['enabled'] == true;
  }
}
