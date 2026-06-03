import 'package:firebase_auth/firebase_auth.dart';

class AdminClaimService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<bool> isAdmin() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    // Force refresh token to fetch latest claims
    final token = await user.getIdTokenResult(true);
    final claims = token.claims ?? {};
    return claims['admin'] == true;
  }
}
