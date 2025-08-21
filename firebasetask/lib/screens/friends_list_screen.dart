import 'package:firebasetask/screens/profile_detail_screen.dart'; // Import the ProfileDetailScreen
import 'package:firebasetask/services/user_service.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebasetask/services/follow_service.dart';

class FriendsListScreen extends StatefulWidget {
  final String userId;

  const FriendsListScreen({super.key, required this.userId});

  @override
  State<FriendsListScreen> createState() => _FriendsListScreenState();
}

class _FriendsListScreenState extends State<FriendsListScreen> {
  final UserService _userService = UserService();
  final FollowService _followService = FollowService();

  Future<List<String>> getListFriends() async {
    var userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.userId)
        .get();

    if (userDoc.exists && userDoc.data()!.containsKey('followers')) {
      return List<String>.from(userDoc['followers']);
    }
    return [];
  }

  Future<List<String>> getUserNames(List<String> listUserId) async {
    List<String> listUserName = [];
    for (var userId in listUserId) {
      String? username = await _userService.findUserById(userId);
      listUserName.add(username);
    }
    return listUserName;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Danh sách bạn bè")),
      body: FutureBuilder<List<String>>(
        future: getListFriends(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Bạn không có bạn bè nào."));
          }

          final followersIds = snapshot.data!;

          return FutureBuilder<List<String>>(
            future: getUserNames(followersIds),
            builder: (context, usernameSnapshot) {
              if (usernameSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!usernameSnapshot.hasData || usernameSnapshot.data!.isEmpty) {
                return const Center(child: Text("Không thể lấy tên bạn bè."));
              }

              final usernames = usernameSnapshot.data!;

              return ListView.builder(
                itemCount: usernames.length,
                itemBuilder: (context, index) {
                  return ElevatedButton(
                    onPressed: () {
                      // When tapping on a user, navigate to ProfileDetailScreen
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProfileDetailScreen(
                            userId: followersIds[index],
                            currentUserId:
                                widget.userId, // Gửi currentUserId từ widget
                          ),
                        ),
                      );
                    },
                    child: ListTile(
                      title: Text(usernames[index]),
                      leading: const CircleAvatar(
                        backgroundImage: AssetImage('assets/avatar.png'),
                      ),
                      subtitle: FutureBuilder<bool>(
                        future: FollowService()
                            .isFollowing(widget.userId, followersIds[index]),
                        builder: (context, followSnapshot) {
                          bool isFollowing = followSnapshot.data ?? false;
                          return Text(
                              isFollowing ? "Đang theo dõi" : "Không theo dõi");
                        },
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () {
                          _followService.removeFollower(
                              followersIds[index], widget.userId, context);
                        },
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await _showAddFriendDialog(context);
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _showAddFriendDialog(BuildContext context) async {
    String newFriendName = '';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Thêm bạn bè mới"),
          content: TextField(
            decoration: const InputDecoration(labelText: "Tên bạn bè"),
            onChanged: (value) => newFriendName = value,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Hủy"),
            ),
            TextButton(
              onPressed: () async {
                if (newFriendName.isNotEmpty) {
                  String? friendId =
                      await _userService.findUserByName(newFriendName);
                  if (friendId != null) {
                    await _addFriend(friendId, context);
                    Navigator.of(context).pop();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Không tìm thấy bạn bè.")),
                    );
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text("Vui lòng điền đầy đủ thông tin.")),
                  );
                }
                if (mounted) {
                  setState(() {});
                }
              },
              child: const Text("Thêm"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _addFriend(String friendId, BuildContext context) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .update({
        'followers': FieldValue.arrayUnion([friendId]),
      });

      await FirebaseFirestore.instance
          .collection('users')
          .doc(friendId)
          .update({
        'followeing': FieldValue.arrayUnion([widget.userId]),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Thêm bạn bè thành công!")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Không thể thêm bạn bè: $e")),
      );
    }
  }
}
