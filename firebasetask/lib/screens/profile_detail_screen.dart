import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebasetask/services/follow_service.dart';
import 'friends_list_screen.dart'; // Import màn hình Danh sách bạn bè

class ProfileDetailScreen extends StatefulWidget {
  final String userId;
  final String currentUserId;

  const ProfileDetailScreen(
      {super.key, required this.userId, required this.currentUserId});

  @override
  _ProfileDetailScreenState createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  bool isFollowing = false;

  @override
  void initState() {
    super.initState();
    _checkIfFollowing();
  }

  void _checkIfFollowing() async {
    bool following =
        await FollowService().isFollowing(widget.currentUserId, widget.userId);
    if (mounted) {
      setState(() {
        isFollowing = following;
      });
    }
  }

  void _toggleFollow() async {
    await FollowService().toggleFollow(widget.currentUserId, widget.userId);
    if (mounted) {
      setState(() {
        isFollowing = !isFollowing;
      });
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isFollowing ? "Đã theo dõi" : "Đã bỏ theo dõi"),
      ),
    );
  }

  // Hàm điều hướng đến màn hình Danh sách bạn bè
  void _navigateToFriendsList() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FriendsListScreen(
          userId: widget.userId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết hồ sơ'),
      ),
      body: SingleChildScrollView(
        // Bọc Column trong SingleChildScrollView để cuộn
        child: Column(
          children: [
            _buildUserInfo(), // Hiển thị thông tin người dùng
            _buildUserActions(), // Hiển thị nút theo dõi và danh sách bạn bè
            _buildUserPosts(), // Hiển thị bài viết của người dùng
          ],
        ),
      ),
    );
  }

  // Xây dựng thông tin người dùng bao gồm avatar và tên
  Widget _buildUserInfo() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userId)
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const CircularProgressIndicator();
          }
          if (snapshot.hasError) {
            return Center(child: Text("Lỗi: ${snapshot.error}"));
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Text("Không tìm thấy người dùng.");
          }

          var userData = snapshot.data!.data() as Map<String, dynamic>;

          // In dữ liệu người dùng để gỡ lỗi
          print(userData);

          // Đảm bảo các trường tồn tại và có giá trị hợp lệ trước khi truy cập
          String avatarUrl = userData['avatarUrl'] ?? '';
          String username = userData['username'] ?? 'Chưa có tên';
          String email = userData['email'] ?? 'Chưa có email';

          ImageProvider imageProvider = avatarUrl.isNotEmpty
              ? NetworkImage(avatarUrl)
              : const AssetImage('assets/image/default_avatar.jpg')
                  as ImageProvider;

          return Column(
            children: [
              CircleAvatar(
                radius: 50,
                backgroundImage: imageProvider,
              ),
              Text(username, style: Theme.of(context).textTheme.headlineMedium),
              Text(email, style: Theme.of(context).textTheme.bodyMedium),
            ],
          );
        },
      ),
    );
  }

  // Xây dựng các nút hành động như Theo dõi và Danh sách bạn bè
  Widget _buildUserActions() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          ElevatedButton(
            onPressed: _toggleFollow,
            child: Text(isFollowing ? 'Đã theo dõi' : 'Theo dõi'),
          ),
          ElevatedButton(
            onPressed: _navigateToFriendsList,
            child: const Text('Danh sách bạn bè'),
          ),
        ],
      ),
    );
  }

  // Hiển thị các bài viết của người dùng
  Widget _buildUserPosts() {
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('posts')
          .where('userId', isEqualTo: widget.userId)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text("Lỗi: ${snapshot.error}"));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("Không có bài viết nào."));
        }

        var posts = snapshot.data!.docs;
        return ListView.builder(
          shrinkWrap:
              true, // Quan trọng để đảm bảo ListView chỉ chiếm không gian cần thiết
          itemCount: posts.length,
          itemBuilder: (context, index) {
            var post = posts[index];
            return ListTile(
              title: Text(post['title']),
              subtitle: Text(post['content']),
            );
          },
        );
      },
    );
  }
}
