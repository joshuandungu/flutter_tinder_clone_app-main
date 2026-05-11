import 'package:flutter/material.dart';
import 'package:flutter_tinder_clone_app/common/color_constants.dart';
import 'package:flutter_tinder_clone_app/models/user_model.dart';
import 'package:flutter_tinder_clone_app/screens/individual_chat_screen.dart';
import 'package:flutter_tinder_clone_app/screens/profile_detail_screen.dart';
import 'package:flutter_tinder_clone_app/services/api_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  _NotificationsScreenState createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<dynamic> notifications = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    final data = await ApiService.fetchNotifications();
    if (mounted) {
      setState(() {
        notifications = data;
        isLoading = false;
      });
    }
  }

  void _handleNotificationTap(dynamic item) async {
    final fromUserObj = item['fromUser'];
    if (fromUserObj == null) return;

    final String? fromUserId =
        fromUserObj is String ? fromUserObj : fromUserObj['_id'];
    if (fromUserId == null) return;

    // Fetch the user profile to pass to the next screen
    final UserModel? user = await ApiService.fetchUserProfile(fromUserId);

    if (user != null && mounted) {
      if (item['type'] == 'match') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProfileDetailScreen(user: user),
          ),
        );
      } else if (item['type'] == 'message') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => IndividualChatScreen(user: user),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorConstants.kWhite,
      appBar: AppBar(
        title: const Text(
          "Notifications",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: ColorConstants.kWhite,
        elevation: 0,
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : notifications.isEmpty
              ? _buildEmptyState()
              : ListView.separated(
                  itemCount: notifications.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = notifications[index];
                    final dateStr = item['createdAt'];
                    final date = dateStr != null
                        ? DateTime.parse(dateStr)
                        : DateTime.now();
                    final timeStr =
                        "${date.hour}:${date.minute.toString().padLeft(2, '0')}";

                    final fromUser = item['fromUser'];
                    final bool hasAvatar = fromUser != null &&
                        fromUser is Map &&
                        fromUser['img'] != null;
                    final String imageUrl = hasAvatar ? fromUser['img'] : '';

                    return ListTile(
                      onTap: () => _handleNotificationTap(item),
                      leading: CircleAvatar(
                        backgroundColor: !hasAvatar
                            ? (item['type'] == 'match'
                                ? ColorConstants.kPrimary.withOpacity(0.1)
                                : Colors.blue.withOpacity(0.1))
                            : Colors.transparent,
                        backgroundImage: hasAvatar
                            ? (imageUrl.startsWith('http')
                                ? NetworkImage(imageUrl)
                                : AssetImage(imageUrl) as ImageProvider)
                            : null,
                        child: !hasAvatar
                            ? Icon(
                                item['type'] == 'match'
                                    ? Icons.favorite
                                    : Icons.message,
                                color: item['type'] == 'match'
                                    ? ColorConstants.kPrimary
                                    : Colors.blue,
                              )
                            : null,
                      ),
                      title: Text(item['title'] ?? '',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(item['body'] ?? ''),
                      trailing: Text(timeStr,
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 12)),
                    );
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Text("No notifications yet",
          style: TextStyle(color: Colors.grey, fontSize: 16)),
    );
  }
}
