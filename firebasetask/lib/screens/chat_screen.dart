import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'chat_detail_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatScreen extends StatefulWidget {
  final String currentUserId;

  const ChatScreen({Key? key, required this.currentUserId}) : super(key: key);

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  @override
  void initState() {
    super.initState();
    // Cập nhật trạng thái thành 'online' khi người dùng đăng nhập
    updateUserStatus(widget.currentUserId, "online");
  }

  @override
  void dispose() {
    // Cập nhật trạng thái thành 'offline' khi người dùng thoát ứng dụng
    updateUserStatus(widget.currentUserId, "offline");
    super.dispose();
  }

  // Hàm cập nhật trạng thái người dùng (online/offline)
  void updateUserStatus(String userId, String status) {
    FirebaseFirestore.instance.collection('users').doc(userId).update({
      'status': status, // Cập nhật trạng thái 'online' hoặc 'offline'
    }).catchError((error) {
      print('Error updating status: $error');
    });
  }

  Future<String> _getChatId(String userId) async {
    QuerySnapshot querySnapshot = await FirebaseFirestore.instance
        .collection('chats')
        .where('participants', arrayContains: userId)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      return querySnapshot.docs.first.id;
    } else {
      DocumentReference chatRef =
          await FirebaseFirestore.instance.collection('chats').add({
        'participants': [widget.currentUserId, userId],
      });
      return chatRef.id;
    }
  }

  Future<bool> _isFriend(String userId) async {
    DocumentReference userDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.currentUserId);
    DocumentSnapshot userSnapshot = await userDoc.get();
    Map<String, dynamic> userData = userSnapshot.data() as Map<String, dynamic>;

    List<dynamic> followingList = userData['following'] ?? [];
    List<dynamic> followersList = userData['followers'] ?? [];

    return followingList.contains(userId) || followersList.contains(userId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Chat 📝📝"),
        backgroundColor: const Color.fromARGB(255, 10, 176, 237),
      ),
      body: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize
              .min, // Use MainAxisSize.min to avoid unbounded height issue
          children: [
            // Display friends horizontally
            Container(
              padding: const EdgeInsets.all(8.0),
              height: 80.0,
              child: FutureBuilder<QuerySnapshot>(
                future: FirebaseFirestore.instance.collection('users').get(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text('No friends.'));
                  }

                  var users = snapshot.data!.docs;
                  return ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      var user = users[index];

                      // Skip the current user
                      if (user.id == widget.currentUserId) {
                        return const SizedBox.shrink();
                      }

                      return FutureBuilder<bool>(
                        future: _isFriend(user.id),
                        builder: (context, isFriendSnapshot) {
                          if (isFriendSnapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const SizedBox.shrink();
                          }

                          if (isFriendSnapshot.hasError ||
                              !isFriendSnapshot.data!) {
                            return const SizedBox.shrink();
                          }

                          return GestureDetector(
                            onTap: () async {
                              // Get the chatId when a friend is tapped
                              String chatId = await _getChatId(user.id);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ChatDetailScreen(
                                    chatId: chatId,
                                    friendName: user['username'] ?? 'No Name',
                                    friendId: user.id, // Pass the friendId here
                                    userId: widget.currentUserId,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 8.0),
                              child: Column(
                                children: [
                                  CircleAvatar(
                                    backgroundImage: AssetImage(
                                        'assets/image/default_avatar.jpg'),
                                    radius: 30, //chinh to nho co avatar
                                  ),
                                  if (user['status'] == 'online')
                                    Container(
                                      margin: const EdgeInsets.only(top: 5.0),
                                      width: 10.0,
                                      height: 16.0,
                                      decoration: BoxDecoration(
                                        color: Colors.green,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  Text(user['username'] ?? 'No Name'),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16.0), // Add spacing

            // Expandable section to show the list of conversations
            Container(
              height: 400, // Limit height for the conversation list
              child: FutureBuilder<QuerySnapshot>(
                future: FirebaseFirestore.instance.collection('users').get(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text('No friends.'));
                  }

                  var users = snapshot.data!.docs;
                  return ListView.builder(
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      var user = users[index];

                      // Skip the current user
                      if (user.id == widget.currentUserId) {
                        return const SizedBox.shrink();
                      }

                      return FutureBuilder<bool>(
                        future: _isFriend(user.id),
                        builder: (context, isFriendSnapshot) {
                          if (isFriendSnapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const SizedBox.shrink();
                          }

                          if (isFriendSnapshot.hasError ||
                              !isFriendSnapshot.data!) {
                            return const SizedBox.shrink();
                          }

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundImage:
                                  AssetImage('assets/image/default_avatar.jpg'),
                            ),
                            title: Text(user['username'] ?? 'No Name'),
                            subtitle: Text(user['status'] ?? 'offline'),
                            onTap: () async {
                              // Get the chatId when a friend is tapped
                              String chatId = await _getChatId(user.id);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ChatDetailScreen(
                                    chatId: chatId,
                                    friendName: user['username'] ?? 'No Name',
                                    friendId: user.id, // Pass the friendId here
                                    userId: widget.currentUserId,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
    );
  }
}
