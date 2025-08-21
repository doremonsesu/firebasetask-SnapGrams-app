import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class FollowService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Hàm thêm bạn bè
  Future<void> addFriend(String currentUserId, String friendId) async {
    try {
      // Kiểm tra nếu người bạn đã tồn tại
      DocumentSnapshot friendSnapshot =
          await _firestore.collection('users').doc(friendId).get();

      if (!friendSnapshot.exists) {
        throw Exception("Người dùng không tồn tại.");
      }

      // Lấy thông tin của người bạn
      String username = friendSnapshot['username'];
      String profileImageUrl = friendSnapshot['profileImageUrl'];

      // Kiểm tra nếu đã có tài liệu bạn bè trong subcollection 'friends'
      DocumentSnapshot currentUserFriendSnapshot =
          await _firestore.collection('users').doc(currentUserId).get();

      if (currentUserFriendSnapshot.exists) {
        print("Đã là bạn bè rồi!");
        return; // Nếu đã là bạn bè thì không làm gì nữa
      }

      // Lấy thông tin của người dùng hiện tại
      DocumentSnapshot currentUserSnapshot =
          await _firestore.collection('users').doc(currentUserId).get();

      if (!currentUserSnapshot.exists) {
        throw Exception("Người dùng hiện tại không tồn tại.");
      }

      String currentUsername = currentUserSnapshot['username'];
      String currentUserProfileImageUrl =
          currentUserSnapshot['profileImageUrl'];

      // Tạo tài liệu mới cho bạn bè trong collection của người dùng hiện tại
      await _firestore.collection('users').doc(currentUserId).set({
        'followers':
            FieldValue.arrayUnion([friendId]), // Dùng timestamp của server
      });

      // Tạo tài liệu mới cho người dùng hiện tại trong collection bạn bè của bạn
      await _firestore.collection('users').doc(friendId).set({
        'following':
            FieldValue.arrayUnion([currentUserId]), // Dùng timestamp của server
      });

      print("Đã thêm bạn bè thành công!");
    } catch (e) {
      print("Lỗi khi thêm bạn bè: $e");
      throw Exception("Không thể thêm bạn bè tại thời điểm này.");
    }
  }

  // Toggle trạng thái theo dõi
  Future<void> toggleFollow(String currentUserId, String profileUserId) async {
    try {
      DocumentReference followingRef = _firestore
          .collection('users')
          .doc(currentUserId)
          .collection('following')
          .doc(profileUserId);

      DocumentReference followersRef = _firestore
          .collection('users')
          .doc(profileUserId)
          .collection('followers')
          .doc(currentUserId);

      final snapshotFollowing = await followingRef.get();

      if (snapshotFollowing.exists) {
        await followingRef.delete();
        await followersRef.delete();
      } else {
        await followingRef.set({'followedAt': FieldValue.serverTimestamp()});
        await followersRef.set({'followedAt': FieldValue.serverTimestamp()});
      }
    } catch (e) {
      print("Lỗi khi thao tác với Firestore: $e");
      throw Exception("Không thể thao tác theo dõi tại thời điểm này.");
    }
  }

  // Kiểm tra người dùng có đang theo dõi profileUserId không
  Future<bool> isFollowing(String currentUserId, String profileUserId) async {
    try {
      final snapshotFollowing = await _firestore
          .collection('users')
          .doc(currentUserId)
          .collection('following')
          .doc(profileUserId)
          .get();

      return snapshotFollowing.exists;
    } catch (e) {
      print("Lỗi khi kiểm tra trạng thái theo dõi: $e");
      return false;
    }
  }

  // Lấy danh sách người mà người dùng hiện tại đang theo dõi
  Future<List<String>> getFollowingList(String currentUserId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('users')
          .doc(currentUserId)
          .collection('following')
          .get();

      List<String> followingList = snapshot.docs.map((doc) => doc.id).toList();
      return followingList;
    } catch (e) {
      print("Lỗi khi lấy danh sách following: $e");
      return [];
    }
  }

  // Lấy danh sách người theo dõi người dùng hiện tại
  Future<List<String>> getFollowersList(String profileUserId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('users')
          .doc(profileUserId)
          .collection('followers')
          .get();

      List<String> followersList = snapshot.docs.map((doc) => doc.id).toList();
      return followersList;
    } catch (e) {
      print("Lỗi khi lấy danh sách followers: $e");
      return [];
    }
  }

  // Lấy danh sách tất cả những người dùng đang theo dõi và được theo dõi
  Future<Map<String, List<String>>> getAllFollowRelations(String userId) async {
    try {
      // Lấy danh sách người dùng đang theo dõi
      List<String> followingList = await getFollowingList(userId);
      // Lấy danh sách người theo dõi người dùng
      List<String> followersList = await getFollowersList(userId);

      return {
        'following': followingList,
        'followers': followersList,
      };
    } catch (e) {
      print("Lỗi khi lấy tất cả mối quan hệ theo dõi: $e");
      return {'following': [], 'followers': []};
    }
  }

  Future<void> removeFollower(
      String userIdFollow, String userId, BuildContext context) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userIdFollow)
        .update({
      'followeing': FieldValue.arrayRemove([userId]),
    });

    await FirebaseFirestore.instance.collection('users').doc(userId).update({
      'followers': FieldValue.arrayRemove([userIdFollow]),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Xóa bạn bè thành công")),
    );
  }
}
