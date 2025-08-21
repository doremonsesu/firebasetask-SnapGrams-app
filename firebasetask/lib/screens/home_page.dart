import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebasetask/screens/login_page.dart';
import 'package:flutter/material.dart';
import 'auth_service.dart';
import 'profile_screen.dart'; // Import ProfileScreen
import 'chat_screen.dart'; // Màn hình trò chuyện mới
import 'friends_list_screen.dart'; // Màn hình danh sách bạn bè mới
import 'package:firebasetask/screens/news_feed_screen.dart'; // Màn hình bảng tin mới

class HomePage extends StatelessWidget {
  final AuthService _authService = AuthService();
  final String currentUserId = "currentUserId";

  HomePage({super.key}); // ID của người dùng hiện tại

  @override
  Widget build(BuildContext context) {
    return Material3BottomNav(
        authService: _authService); // Truyền authService vào Bottom Navigation
  }
}

class Material3BottomNav extends StatefulWidget {
  final AuthService authService; // Truyền AuthService như một thuộc tính

  const Material3BottomNav({super.key, required this.authService});

  @override
  State<Material3BottomNav> createState() => _Material3BottomNavState();
}

class _Material3BottomNavState extends State<Material3BottomNav> {
  int _selectedIndex = 0;
  String? userId;

  Future<void> getIdUser() async {
    User? user = FirebaseAuth.instance.currentUser;
    setState(() {
      userId = user?.uid;
    });
  }

  @override
  void initState() {
    super.initState();
    getIdUser();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          decoration: const InputDecoration(
            hintText: "Tìm bạn bè, tin nhắn...",
            prefixIcon: Icon(Icons.search),
            border: InputBorder.none,
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.symmetric(vertical: 8.0),
          ),
          style: const TextStyle(color: Colors.black),
          onSubmitted: (query) {
            // Xử lý tìm kiếm khi người dùng nhập xong
            print("Search query: $query");
          },
        ),
        leading: IconButton(
          icon: const Icon(Icons.logout),
          onPressed: () async {
            await widget.authService.signOut();
            Navigator.pushReplacement(context,
                MaterialPageRoute(builder: (context) => const LoginPage()));
          },
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: CircleAvatar(
              backgroundImage: AssetImage('assets/avatar.png'),
              radius: 18,
            ),
          ),
        ],
      ),
      body: userId == null
          ? const Center(child: CircularProgressIndicator())
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: IndexedStack(
                index: _selectedIndex,
                children: [
                  const HomePageContent(),
                  const NewsFeedScreen(),
                  ChatScreen(
                      currentUserId: userId!), // Truyền currentUserId vào
                  FriendsListScreen(userId: userId!),
                  ProfileScreen(userId: userId!, currentUserId: userId!),
                ],
              ),
            ),
      bottomNavigationBar: NavigationBar(
        animationDuration: const Duration(seconds: 1),
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        destinations: _navBarItems,
      ),
    );
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }
}

// Nội dung cho trang chính
class HomePageContent extends StatelessWidget {
  const HomePageContent({super.key});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        // Giả lập làm mới dữ liệu
        await Future.delayed(const Duration(seconds: 1));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Dữ liệu đã được làm mới")),
        );
      },
      child: Center(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text("Chào mừng đến với trang chính!"),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    // Điều hướng đến màn hình Hồ Sơ
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ProfileScreen(
                          userId: "targetUserId",
                          currentUserId: "currentUserId",
                        ),
                      ),
                    );
                  },
                  child: const Text("Xem Hồ Sơ"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Các mục trong thanh điều hướng dưới với badge cho thông báo
const _navBarItems = [
  NavigationDestination(
    icon: Icon(Icons.home_outlined),
    selectedIcon: Icon(Icons.home_rounded),
    label: 'Trang chủ',
  ),
  NavigationDestination(
    icon: Icon(Icons.bookmark_border_outlined),
    selectedIcon: Icon(Icons.bookmark_rounded),
    label: 'Bảng tin',
  ),
  NavigationDestination(
    icon: BadgeIcon(
      icon: Icon(Icons.chat_bubble_outline),
      badgeText: '5', // Số lượng tin nhắn chưa đọc
    ),
    selectedIcon: BadgeIcon(
      icon: Icon(Icons.chat),
      badgeText: '5', // Số lượng tin nhắn chưa đọc
    ),
    label: 'Trò chuyện',
  ),
  NavigationDestination(
    icon: Icon(Icons.people_outline),
    selectedIcon: Icon(Icons.people),
    label: 'Bạn bè',
  ),
  NavigationDestination(
    icon: Icon(Icons.person_outline_rounded),
    selectedIcon: Icon(Icons.person_rounded),
    label: 'Hồ Sơ',
  ),
];

// Widget Badge để hiển thị thông báo
class BadgeIcon extends StatelessWidget {
  final Widget icon;
  final String badgeText;

  const BadgeIcon({
    super.key,
    required this.icon,
    required this.badgeText,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned(
          right: -6,
          top: -6,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(8),
            ),
            constraints: const BoxConstraints(
              minWidth: 16,
              minHeight: 16,
            ),
            child: Text(
              badgeText,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}
