import 'package:flutter/material.dart';
import 'friends_list_screen.dart';
import 'package:firebasetask/services/follow_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'profile_edit_screen.dart'; // import màn hình chỉnh sửa hồ sơ

class ProfileScreen extends StatefulWidget {
  final dynamic userId;
  final dynamic currentUserId;

  const ProfileScreen(
      {super.key, required this.userId, required this.currentUserId});

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool isFollowing = false;
  late Future<List<DocumentSnapshot>> userPosts;

  @override
  void initState() {
    super.initState();
    _checkIfFollowing();
    userPosts = _fetchUserPosts();
  }

  // Kiểm tra nếu người dùng hiện tại đang theo dõi người dùng này
  void _checkIfFollowing() async {
    bool following =
        await FollowService().isFollowing(widget.currentUserId, widget.userId);
    if (mounted) {
      setState(() {
        isFollowing = following;
      });
    }
  }

  // Bật/Tắt theo dõi người dùng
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

  // Fetch the user's posts from Firestore
  Future<List<DocumentSnapshot>> _fetchUserPosts() async {
    QuerySnapshot snapshot = await FirebaseFirestore.instance
        .collection('newsfeed') // Sử dụng collection 'newsfeed'
        .where('userId', isEqualTo: widget.userId) // Lọc theo userId
        .orderBy('timestamp', descending: true) // Sắp xếp theo timestamp
        .get();

    return snapshot.docs;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          _buildUserInfo(),
          _buildActionButtons(),
          Expanded(child: _buildUserPosts()),
        ],
      ),
    );
  }

  // Hiển thị thông tin người dùng
  Widget _buildUserInfo() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('users')
            .doc(widget.currentUserId)
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const CircularProgressIndicator();
          }
          if (snapshot.hasError) {
            return const Icon(Icons.error);
          }
          if (!snapshot.hasData || snapshot.data?.data() == null) {
            return const Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundImage:
                      AssetImage("assets/image/default_avatar.jpg"),
                ),
                SizedBox(height: 8),
                Text("Không tìm thấy người dùng",
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ],
            );
          }

          // Lấy dữ liệu người dùng từ Firestore
          var userData = snapshot.data!.data() as Map<String, dynamic>;
          String imageUrl = userData['profileImageUrl'] ?? '';
          String username = userData['username'] ?? "Tên người dùng";
          String email = userData['email'] ?? "Không có email";

          // Kiểm tra URL của hình ảnh
          ImageProvider imageProvider = imageUrl.isNotEmpty
              ? (Uri.parse(imageUrl).isAbsolute
                  ? NetworkImage(imageUrl) // URL hợp lệ
                  : const AssetImage("assets/image/default_avatar.jpg")
                      as ImageProvider)
              : const AssetImage("assets/image/default_avatar.jpg")
                  as ImageProvider;

          return Column(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundImage: imageProvider,
              ),
              const SizedBox(height: 8),
              Text(username,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
              Text(email),
            ],
          );
        },
      ),
    );
  }

  // Hiển thị các nút hành động (Theo dõi, Thêm bạn bè, Xem danh sách bạn bè)
  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        ElevatedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) =>
                      ProfileEditScreen(userId: widget.userId)),
            ).then((value) {
              setState(() {});
            });
          },
          child: const Text("Chỉnh sửa hồ sơ cá nhân"),
        ),
        ElevatedButton(
          onPressed: _viewFriendsList,
          child: const Text("Bạn bè"),
        ),
      ],
    );
  }

  // Hiển thị danh sách bài đăng của người dùng
  Widget _buildUserPosts() {
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('newsFeed') // Sử dụng collection 'newsfeed'
          .where('userId', isEqualTo: widget.userId) // Lọc theo userId
          .orderBy('timestamp', descending: true) // Sắp xếp theo timestamp
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('Không có bài đăng nào.'));
        }

        var posts = snapshot.data!.docs;
        return ListView.builder(
          itemCount: posts.length,
          itemBuilder: (context, index) {
            var post = posts[index];
            var postData = post.data() as Map<String, dynamic>;
            String content = postData['content'] ?? 'Không có nội dung';
            String timestamp = postData['timestamp'] != null
                ? (postData['timestamp'] as Timestamp).toDate().toString()
                : 'Không có ngày đăng';
            String? imageUrl = postData['imageUrl']; // Kiểm tra hình ảnh nếu có

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              child: ListTile(
                  title: Text(content, style: const TextStyle(fontSize: 16)),
                  subtitle: Text('Ngày đăng: $timestamp'),
                  leading: Image.asset("assets/image/default_avatar.jpg")
                  // imageUrl != null
                  //     ? Image.network(imageUrl,
                  //         width: 50, height: 50) // Hiển thị hình ảnh nếu có
                  //     : const Icon(Icons.article),
                  ),
            );
          },
        );
      },
    );
  }

  // Điều hướng đến màn hình danh sách bạn bè
  void _viewFriendsList() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FriendsListScreen(userId: widget.userId),
      ),
    );
  }
}
