import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<User?> signIn(String email, String password) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential.user; // Đây có thể là User? (nullable)
    } catch (e) {
      print(e); // In lỗi ra console
      return null; // Trả về null nếu có lỗi
    }
  }

  Future<User?> register(String email, String password) async {
    try {
      UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential.user; // Đây có thể là User? (nullable)
    } catch (e) {
      print(e); // In lỗi ra console
      return null; // Trả về null nếu có lỗi
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
