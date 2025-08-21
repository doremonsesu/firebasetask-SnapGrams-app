import 'package:cloud_firestore/cloud_firestore.dart';

class UserService {
  Future<String?> findUserByName(String username) async {
    var querySnap = await FirebaseFirestore.instance
        .collection('users')
        .where('username', isEqualTo: username)
        .limit(1)
        .get();

    if (querySnap.docs.isNotEmpty) {
      return querySnap.docs.first.id; // Trả về userId
    } else {
      return null; // Trả về null nếu không tìm thấy user
    }
  }

  Future<String> findUserById(String userId) async {
    var userSnap =
        await FirebaseFirestore.instance.collection('users').doc(userId).get();
    return userSnap['username'];
  }
}
