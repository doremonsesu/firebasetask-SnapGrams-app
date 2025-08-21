import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

class NewsFeedScreen extends StatefulWidget {
  const NewsFeedScreen({super.key});

  @override
  State<NewsFeedScreen> createState() => _NewsFeedScreenState();
}

class _NewsFeedScreenState extends State<NewsFeedScreen> {
  final TextEditingController _newsController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _commentController = TextEditingController();

  List<FeedItem> _newsFeed = [];
  String? _currentUserId;
  String? _currentUserName;
  String? _currentUserAvatarUrl;
  XFile? _image;

  @override
  void initState() {
    super.initState();
    _getCurrentUserData();
    _fetchNewsFeed();
  }

  Future<void> _getCurrentUserData() async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _currentUserId = user.uid;
      });

      final userSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userSnapshot.exists) {
        final data = userSnapshot.data() as Map<String, dynamic>;
        setState(() {
          _currentUserName = data['name'];
          _currentUserAvatarUrl = data['avatarUrl'];
        });
      }
    } else {
      _showSnackBar('Bạn cần đăng nhập để xem bảng tin.');
    }
  }

  Future<void> _fetchNewsFeed() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('newsFeed')
          .orderBy('timestamp', descending: true)
          .get();

      setState(() {
        _newsFeed = snapshot.docs.map((doc) {
          return FeedItem.fromDoc(doc);
        }).toList();
      });
    } catch (e) {
      _showSnackBar('Lỗi khi tải bảng tin: $e');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickImage() async {
    try {
      final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        setState(() => _image = pickedFile);
      }
    } catch (e) {
      _showSnackBar('Lỗi khi chọn ảnh: $e');
    }
  }

  Future<String?> _uploadImage(XFile image) async {
    try {
      final file = File(image.path);
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('newsFeedImages/${DateTime.now().toString()}');
      final uploadTask = storageRef.putFile(file);
      final snapshot = await uploadTask.whenComplete(() {});
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      _showSnackBar('Lỗi khi tải ảnh lên: $e');
      return null;
    }
  }

  Future<void> _addNews(String content) async {
    if (_currentUserId == null || content.isEmpty) return;

    try {
      String imageUrl = '';
      if (_image != null) {
        imageUrl = await _uploadImage(_image!) ?? '';
      }

      final newPost = {
        'content': content,
        'imageUrl': imageUrl,
        'userId': _currentUserId,
        'userName': _currentUserName,
        'userAvatarUrl': _currentUserAvatarUrl,
        'timestamp': Timestamp.now(),
        'likes': [],
      };

      await FirebaseFirestore.instance.collection('newsFeed').add(newPost);

      _fetchNewsFeed();
      _newsController.clear();
      setState(() => _image = null);
      _showSnackBar('Đã đăng bài thành công!');
    } catch (e) {
      _showSnackBar('Lỗi khi đăng bài: $e');
    }
  }

  Future<void> _toggleLike(String postId, List likes) async {
    if (_currentUserId == null) return;

    final isLiked = likes.contains(_currentUserId);
    final newLikes = isLiked
        ? FieldValue.arrayRemove([_currentUserId])
        : FieldValue.arrayUnion([_currentUserId]);

    try {
      await FirebaseFirestore.instance
          .collection('newsFeed')
          .doc(postId)
          .update({'likes': newLikes});

      _fetchNewsFeed();
    } catch (e) {
      _showSnackBar('Lỗi khi thích bài viết: $e');
    }
  }

  Future<void> _addComment(String postId, String comment) async {
    if (comment.isEmpty || _currentUserId == null) return;

    final commentData = {
      'content': comment,
      'userId': _currentUserId,
      'userName': _currentUserName,
      'userAvatarUrl': _currentUserAvatarUrl,
      'timestamp': Timestamp.now(),
    };

    try {
      await FirebaseFirestore.instance
          .collection('newsFeed')
          .doc(postId)
          .collection('comments')
          .add(commentData);

      _showSnackBar('Đã thêm nhận xét!');
    } catch (e) {
      _showSnackBar('Lỗi khi thêm nhận xét: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Bảng tin")),
      body: Column(
        children: [
          _buildPostInput(),
          if (_image != null)
            Image.file(File(_image!.path), height: 200, fit: BoxFit.cover),
          _buildNewsFeed(),
        ],
      ),
    );
  }

  Widget _buildPostInput() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.add_a_photo),
            onPressed: _pickImage,
          ),
          Expanded(
            child: TextField(
              controller: _newsController,
              decoration: InputDecoration(
                hintText: 'Bạn đang nghĩ gì?',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: () {
                    if (_newsController.text.isNotEmpty) {
                      _addNews(_newsController.text);
                    }
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNewsFeed() {
    return Expanded(
      child: _newsFeed.isEmpty
          ? const Center(child: Text("Không có bài đăng nào!"))
          : ListView.separated(
              itemCount: _newsFeed.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final item = _newsFeed[index];
                return Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Avatar và nút 3 chấm
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundImage: AssetImage(
                                            "assets/image/default_avatar.jpg")
                                        as ImageProvider,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    item.userName ?? 'Người dùng',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              IconButton(
                                icon: const Icon(Icons.more_vert),
                                onPressed: () =>
                                    _showPostMenu(item.id, item.content),
                              ),
                            ],
                          ),

                          // Nội dung bài đăng
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              item.content,
                              style: const TextStyle(
                                fontSize: 18,
                                height: 1.5, // Dễ đọc hơn
                              ),
                            ),
                          ),

                          // Nếu có ảnh
                          if (item.imageUrl.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Image.network(
                                item.imageUrl,
                                fit: BoxFit.cover,
                              ),
                            ),

                          // Row chứa Like và Comment
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                Column(
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        Icons.thumb_up,
                                        color:
                                            item.likes.contains(_currentUserId)
                                                ? Colors.blue
                                                : Colors.grey,
                                      ),
                                      onPressed: () =>
                                          _toggleLike(item.id, item.likes),
                                    ),
                                    Text(
                                      '${item.likes.length} Thích',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                                Column(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.comment,
                                          color: Colors.grey),
                                      onPressed: () =>
                                          _showCommentsDialog(item.id),
                                    ),
                                    const Text(
                                      'Bình luận',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Phần comment bên dưới
                          _buildCommentsSection(item.id),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  void _showCommentsDialog(String postId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Bình luận'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Danh sách nhận xét
              Expanded(
                child: FutureBuilder<QuerySnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('newsFeed')
                      .doc(postId)
                      .collection('comments')
                      .orderBy('timestamp', descending: true)
                      .get(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Text('Chưa có nhận xét nào.');
                    }
                    return ListView(
                      children: snapshot.data!.docs.map((doc) {
                        final comment = doc.data() as Map<String, dynamic>;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundImage: comment['userAvatarUrl'] != null &&
                                    comment['userAvatarUrl'].isNotEmpty
                                ? NetworkImage(comment['userAvatarUrl'])
                                : const AssetImage(
                                        "assets/image/default_avatar.jpg")
                                    as ImageProvider,
                          ),
                          title: Text(comment['userName']),
                          subtitle: Text(comment['content']),
                        );
                      }).toList(),
                    );
                  },
                ),
              ),

              // Nhập nhận xét mới
              TextField(
                controller: _commentController,
                decoration: const InputDecoration(
                  hintText: 'Viết bình luận...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                if (_commentController.text.isNotEmpty) {
                  _addComment(postId, _commentController.text);
                  _commentController.clear();
                  Navigator.pop(context);
                }
              },
              child: const Text('Gửi'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
          ],
        );
      },
    );
  }

  void _showPostMenu(String postId, String content) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text("Chỉnh sửa"),
              onTap: () {
                Navigator.pop(context);
                _editPost(postId, content);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text("Xóa"),
              onTap: () {
                Navigator.pop(context);
                _deletePost(postId);
              },
            ),
          ],
        );
      },
    );
  }

  void _editPost(String postId, String currentContent) async {
    TextEditingController editController =
        TextEditingController(text: currentContent);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Chỉnh sửa bài đăng"),
          content: TextField(
            controller: editController,
            maxLines: 4,
            decoration:
                const InputDecoration(hintText: 'Nhập nội dung bài đăng...'),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text("Hủy"),
            ),
            TextButton(
              onPressed: () async {
                String newContent = editController.text;
                if (newContent.isNotEmpty) {
                  try {
                    await FirebaseFirestore.instance
                        .collection('newsFeed')
                        .doc(postId)
                        .update({'content': newContent});
                    _fetchNewsFeed();
                    Navigator.pop(context);
                    _showSnackBar('Đã cập nhật bài viết!');
                  } catch (e) {
                    _showSnackBar('Lỗi khi chỉnh sửa bài viết: $e');
                  }
                }
              },
              child: const Text("Lưu"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _updatePost(String postId, String updatedContent) async {
    try {
      await FirebaseFirestore.instance
          .collection('newsFeed')
          .doc(postId)
          .update({'content': updatedContent});
      _fetchNewsFeed();
      _showSnackBar('Bài đăng đã được cập nhật!');
    } catch (e) {
      _showSnackBar('Lỗi khi cập nhật bài đăng: $e');
    }
  }

  void _deletePost(String postId) async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Xóa bài đăng"),
          content: const Text("Bạn chắc chắn muốn xóa bài đăng này không?"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text("Hủy"),
            ),
            TextButton(
              onPressed: () async {
                try {
                  await FirebaseFirestore.instance
                      .collection('newsFeed')
                      .doc(postId)
                      .delete();
                  _fetchNewsFeed();
                  Navigator.pop(context);
                  _showSnackBar('Đã xóa bài viết!');
                } catch (e) {
                  _showSnackBar('Lỗi khi xóa bài viết: $e');
                }
              },
              child: const Text("Xóa"),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCommentsSection(String postId) {
    return Column(
      children: [
        TextField(
          controller: _commentController,
          decoration: InputDecoration(
            hintText: 'Nhận xét...',
            suffixIcon: IconButton(
              icon: const Icon(Icons.send),
              onPressed: () {
                _addComment(postId, _commentController.text);
                _commentController.clear();
              },
            ),
          ),
        ),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('newsFeed')
              .doc(postId)
              .collection('comments')
              .orderBy('timestamp', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                  child: Text('Lỗi khi tải nhận xét: ${snapshot.error}'));
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(child: Text('Chưa có nhận xét nào.'));
            }

            final comments =
                snapshot.data!.docs.map((doc) => Comment.fromDoc(doc)).toList();

            return ListView.builder(
              shrinkWrap: true,
              itemCount: comments.length,
              itemBuilder: (context, index) {
                final comment = comments[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundImage: comment.userAvatarUrl != null &&
                            comment.userAvatarUrl!.isNotEmpty
                        ? NetworkImage(comment.userAvatarUrl!)
                        : const AssetImage("assets/image/default_avatar.jpg")
                            as ImageProvider,
                  ),
                  title: Text(comment.userName ?? 'Người dùng'),
                  subtitle: Text(comment.content),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class FeedItem {
  final String id;
  final String content;
  final String imageUrl;
  final String userId;
  final String? userName;
  final String? userAvatarUrl;
  final List likes;

  FeedItem({
    required this.id,
    required this.content,
    required this.imageUrl,
    required this.userId,
    this.userName,
    this.userAvatarUrl,
    required this.likes,
  });

  factory FeedItem.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FeedItem(
      id: doc.id,
      content: data['content'],
      imageUrl: data['imageUrl'] ?? '',
      userId: data['userId'],
      userName: data['userName'],
      userAvatarUrl: data['userAvatarUrl'],
      likes: List.from(data['likes']),
    );
  }
}

class Comment {
  final String content;
  final String userId;
  final String? userName;
  final String? userAvatarUrl;

  Comment({
    required this.content,
    required this.userId,
    this.userName,
    this.userAvatarUrl,
  });

  factory Comment.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Comment(
      content: data['content'],
      userId: data['userId'],
      userName: data['userName'],
      userAvatarUrl: data['userAvatarUrl'],
    );
  }
}
