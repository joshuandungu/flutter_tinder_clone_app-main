import 'package:flutter/material.dart';
import 'package:flutter_tinder_clone_app/common/color_constants.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter_tinder_clone_app/models/user_model.dart';
import 'package:flutter_tinder_clone_app/screens/auth_screen.dart';
import 'package:flutter_tinder_clone_app/models/message_model.dart';
import 'package:flutter_tinder_clone_app/services/api_service.dart';
import 'package:flutter_tinder_clone_app/screens/individual_chat_screen.dart';
import 'package:flutter_tinder_clone_app/screens/profile_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/*
Title:ChatScreen
Purpose:ChatScreen
Created By:Kalpesh Khandla
*/

class ChatScreen extends StatefulWidget {
  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  List<UserModel> matches = [];
  Map<String, MessageModel> chatPreviews = {};
  bool isLoading = true;
  String? userId;
  late IO.Socket socket;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    // Clean up socket connection when leaving the screen
    socket.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    userId = prefs.getString('userId');

    if (userId == null) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AuthScreen()),
        );
      }
      return;
    }

    final data = await ApiService.fetchConversations();
    if (mounted) {
      List<UserModel> fetchedMatches = [];
      Map<String, MessageModel> previews = {};

      for (var item in data) {
        final user = UserModel.fromJson(item['user']);
        fetchedMatches.add(user);
        if (item['lastMessage'] != null) {
          previews[user.id] = MessageModel.fromJson(item['lastMessage']);
        }
      }

      setState(() {
        matches = fetchedMatches;
        chatPreviews = previews;
        isLoading = false;
      });

      _initSocket();
    }
  }

  void _initSocket() {
    // Initialize socket to listen for real-time message updates on the chat list
    socket = IO.io('http://10.199.85.91:3000', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': false,
      'query': {'userId': userId},
    });

    socket.connect();

    socket.on('receive_message', (data) {
      if (mounted) {
        final MessageModel newMsg = MessageModel.fromJson(data);
        // Determine the ID of the person we are chatting with
        final String partnerId =
            newMsg.senderId == userId ? newMsg.receiverId : newMsg.senderId;

        setState(() {
          // Update the preview text
          chatPreviews[partnerId] = newMsg;

          // Modern standard: move the user with the newest message to the top of the list
          final index = matches.indexWhere((u) => u.id == partnerId);
          if (index != -1) {
            final user = matches.removeAt(index);
            matches.insert(0, user);
          }
        });
      }
    });

    socket.onDisconnect((_) => debugPrint('Chat List Socket Disconnected'));
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
          backgroundColor: ColorConstants.kWhite,
          body: isLoading
              ? const Center(child: CircularProgressIndicator())
              : getBody()),
    );
  }

  Widget getBody() {
    var size = MediaQuery.of(context).size;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 50),
          child: TabBar(
            indicatorColor: ColorConstants.kPrimary,
            indicatorWeight: 3,
            labelColor: ColorConstants.kPrimary,
            unselectedLabelColor: ColorConstants.kBlack.withValues(alpha: 0.5),
            labelStyle:
                const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            tabs: const [
              Tab(text: "Messages"),
              Tab(text: "Matches"),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          child: Container(
            height: 38,
            decoration: BoxDecoration(
              color: ColorConstants.kGrey.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(5),
            ),
            child: TextField(
              cursorColor: ColorConstants.kBlack.withValues(alpha: 0.5),
              decoration: InputDecoration(
                border: InputBorder.none,
                prefixIcon: Icon(
                  Icons.search,
                  color: ColorConstants.kBlack.withValues(alpha: 0.5),
                ),
                hintText: "Search ${matches.length} Matches",
              ),
            ),
          ),
        ),
        Expanded(
          child: TabBarView(
            children: [
              _buildMessagesTab(size),
              _buildMatchesTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMessagesTab(Size size) {
    final activeConversations =
        matches.where((u) => chatPreviews.containsKey(u.id)).toList();
    final newMatches =
        matches.where((u) => !chatPreviews.containsKey(u.id)).toList();

    if (matches.isEmpty) {
      return const Center(child: Text("No conversations yet."));
    }

    return ListView(
      children: [
        if (newMatches.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.all(15),
            child: Text(
              "New Matches",
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: ColorConstants.kPrimary),
            ),
          ),
          SizedBox(
            height: 110,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 15),
              itemCount: newMatches.length,
              itemBuilder: (context, index) =>
                  _buildMatchAvatar(newMatches[index]),
            ),
          ),
          const Divider(),
        ],
        ListView.separated(
          padding: const EdgeInsets.all(15),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: activeConversations.length,
          separatorBuilder: (context, index) => const SizedBox(height: 20),
          itemBuilder: (context, index) {
            final user = activeConversations[index];
            final lastMessage = chatPreviews[user.id];
            final bool isUnread =
                lastMessage?.isSeen == false && lastMessage?.senderId != userId;

            return InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => IndividualChatScreen(user: user),
                  ),
                ).then((_) =>
                    _loadData()); // Refresh data when returning from chat
              },
              child: Row(
                children: <Widget>[
                  Stack(
                    children: [
                      _buildUserAvatar(user, size: 70),
                      if (isUnread)
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Container(
                            width: 15,
                            height: 15,
                            decoration: BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          user.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          lastMessage == null
                              ? "Say hi to ${user.name}!"
                              : (lastMessage.text.startsWith('http')
                                  ? (lastMessage.text.toLowerCase().contains('.mp4') ||
                                          lastMessage.text.toLowerCase().contains('.mov')
                                      ? "🎥 Video"
                                      : "📷 Photo")
                                  : lastMessage.text),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight:
                                isUnread ? FontWeight.bold : FontWeight.normal,
                            color: isUnread
                                ? Colors.black
                                : ColorConstants.kBlack.withValues(alpha: 0.8),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildMatchesTab() {
    return GridView.builder(
      padding: const EdgeInsets.all(15),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 15,
        mainAxisSpacing: 15,
        childAspectRatio: 0.8,
      ),
      itemCount: matches.length,
      itemBuilder: (context, index) {
        return _buildMatchCard(matches[index]);
      },
    );
  }

  Widget _buildMatchCard(UserModel user) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => IndividualChatScreen(user: user),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          image: DecorationImage(
            image: user.img.startsWith('http')
                ? NetworkImage(user.img)
                : AssetImage(user.img) as ImageProvider,
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Colors.black.withValues(alpha: 0.8), Colors.transparent],
            ),
          ),
          padding: const EdgeInsets.all(10),
          alignment: Alignment.bottomLeft,
          child: Text(
            user.name,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
      ),
    );
  }

  Widget _buildMatchAvatar(UserModel user) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => IndividualChatScreen(user: user),
          ),
        ).then((_) => _loadData());
      },
      child: Padding(
        padding: const EdgeInsets.only(right: 20),
        child: Column(
          children: [
            _buildUserAvatar(user, size: 70),
            const SizedBox(height: 10),
            SizedBox(
              width: 70,
              child: Align(
                child: Text(
                  user.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserAvatar(UserModel user, {double size = 70}) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: user.story
                  ? Border.all(color: ColorConstants.kPrimary, width: 3)
                  : null,
            ),
            child: Padding(
              padding: EdgeInsets.all(user.story ? 3.0 : 0),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  image: DecorationImage(
                    image: user.img.startsWith('http')
                        ? NetworkImage(user.img)
                        : AssetImage(user.img) as ImageProvider,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),
          if (user.online)
            Positioned(
              bottom: 2,
              right: 2,
              child: Container(
                width: size * 0.25,
                height: size * 0.25,
                decoration: BoxDecoration(
                  color: ColorConstants.kGreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: ColorConstants.kWhite, width: 3),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
