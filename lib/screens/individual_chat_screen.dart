import 'dart:async';
import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_tinder_clone_app/common/color_constants.dart';
import 'package:flutter_tinder_clone_app/models/message_model.dart';
import 'package:flutter_tinder_clone_app/models/user_model.dart';
import 'package:flutter_tinder_clone_app/services/api_service.dart';
import 'package:flutter_tinder_clone_app/screens/call_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class IndividualChatScreen extends StatefulWidget {
  final UserModel user;

  const IndividualChatScreen({Key? key, required this.user}) : super(key: key);

  @override
  _IndividualChatScreenState createState() => _IndividualChatScreenState();
}

class _IndividualChatScreenState extends State<IndividualChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<MessageModel> messages = [];
  bool isLoading = true;
  String? currentUserId;
  bool isOtherUserTyping = false;
  bool _iAmTyping = false;
  Timer? _typingTimer;
  late IO.Socket socket;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _setupChat();
  }

  Future<void> _setupChat() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    currentUserId = prefs.getString('userId');

    _messageController.addListener(_onTypingChanged);
    _loadMessages();
    _initSocket();
  }

  Future<void> _loadMessages() async {
    final data = await ApiService.fetchMessages(widget.user.id);
    if (mounted) {
      setState(() {
        messages = data;
        isLoading = false;
      });
      _scrollToBottom();
      _markMessagesAsSeen();
    }
  }

  void _initSocket() async {
    // Replace with your actual server URL
    socket = IO.io('http://10.199.85.91:3000', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': false,
      'query': {'userId': currentUserId},
    });

    socket.connect();

    socket.onConnect((_) {
      debugPrint('Connected to Socket.io');
      // Join a unique room for this pair of users
      socket.emit('join_conversation', _getConversationId());
    });

    socket.on('messages_seen', (data) {
      if (mounted) {
        setState(() {
          for (var msg in messages) {
            if (msg.senderId == currentUserId) msg.isSeen = true;
          }
        });
      }
    });

    socket.on('user_typing', (data) {
      if (mounted) {
        setState(() {
          isOtherUserTyping = data['isTyping'] ?? false;
        });
      }
    });

    socket.on('message_unsent', (data) {
      if (mounted) {
        setState(() {
          messages.removeWhere((m) => m.id == data['messageId']);
        });
      }
    });

    socket.on('receive_message', (data) {
      if (mounted) {
        final String? incomingTempId = data['tempId'];

        setState(() {
          // Optimistic UI: Replace local temp message with the official server response
          if (incomingTempId != null && data['senderId'] == currentUserId) {
            final index = messages.indexWhere((m) => m.id == incomingTempId);
            if (index != -1) {
              messages[index] = MessageModel.fromJson(data);
              return;
            }
          }

          // Check if message already exists to prevent duplicates
          final bool exists =
              messages.any((m) => m.id == data['_id'] || m.id == data['id']);
          if (exists) return;

          messages.add(MessageModel.fromJson(data));
        });
        _scrollToBottom();
        _markMessagesAsSeen();
      }
    });

    socket.onDisconnect((_) => debugPrint('Disconnected from Socket.io'));
  }

  void _markMessagesAsSeen() {
    socket.emit('mark_as_seen', {
      'conversationId': _getConversationId(),
      'userId': currentUserId,
    });
  }

  void _onTypingChanged() {
    if (_messageController.text.isNotEmpty && !_iAmTyping) {
      _iAmTyping = true;
      socket.emit('typing', {
        'conversationId': _getConversationId(),
        'isTyping': true,
      });
    }

    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 2), () {
      if (_iAmTyping) {
        _iAmTyping = false;
        socket.emit('typing', {
          'conversationId': _getConversationId(),
          'isTyping': false,
        });
      }
    });
  }

  String _getConversationId() {
    List<String> ids = [currentUserId!, widget.user.id];
    ids.sort(); // Sort to ensure both users generate the same ID
    return ids.join('_');
  }

  void _sendMessage(
      {String? text, String? mediaUrl, String type = 'text'}) async {
    if (currentUserId == null) return;

    final String content = text ?? mediaUrl ?? "";
    final String tempId = DateTime.now().millisecondsSinceEpoch.toString();

    // 1. Optimistic Update: Add to list immediately
    final optimisticMsg = MessageModel.fromJson({
      '_id': tempId,
      'senderId': currentUserId,
      'receiverId': widget.user.id,
      'text': content,
      'messageType': type,
      'createdAt': DateTime.now().toIso8601String(),
      'isSeen': false,
    });

    setState(() {
      messages.add(optimisticMsg);
    });
    _scrollToBottom();
    _messageController.clear();

    final messageData = {
      'tempId': tempId,
      'conversationId': _getConversationId(),
      'sender': currentUserId, // Aligned with Mongoose Schema
      'receiver': widget.user.id, // Aligned with Mongoose Schema
      'text': content,
      'messageType': type,
      'mediaUrl': mediaUrl,
    };

    final bool isSaved = await ApiService.sendMessage(messageData);

    if (isSaved) {
      if (socket.connected) {
        socket.emit('send_message', messageData);
      }

      // Note: We avoid adding the message to the list here to prevent duplicates,
      // as the 'receive_message' socket listener will handle the UI update
      // once the server confirms the broadcast.
    } else {
      if (mounted) {
        setState(() {
          messages.removeWhere((m) => m.id == tempId);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("Message failed to save. Please try again.")),
        );
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _initiateCall({required bool isVideo}) async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.microphone,
      if (isVideo) Permission.camera,
    ].request();

    if (statuses[Permission.microphone] == PermissionStatus.granted &&
        (!isVideo || statuses[Permission.camera] == PermissionStatus.granted)) {
      String channelName = "call_${currentUserId}_${widget.user.id}";

      // Note: You should emit a 'call_user' event via your socket here

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CallScreen(
              channelName: channelName,
              isVideo: isVideo,
              targetUser: widget.user,
            ),
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("Camera and Microphone permissions are required.")),
        );
      }
    }
  }

  void _showMediaOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.image),
              title: const Text('Share Image / GIF'),
              onTap: () {
                Navigator.pop(context);
                _handleMediaSelection(ImageSource.gallery, false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Share Video'),
              onTap: () {
                Navigator.pop(context);
                _handleMediaSelection(ImageSource.gallery, true);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleMediaSelection(ImageSource source, bool isVideo) async {
    final XFile? file = isVideo
        ? await _picker.pickVideo(source: source)
        : await _picker.pickImage(source: source);

    if (file != null) {
      setState(() => isLoading = true);
      final String? mediaUrl = await ApiService.uploadChatMedia(file);
      if (mediaUrl != null) {
        _sendMessage(
          mediaUrl: mediaUrl,
          type: isVideo ? 'video' : 'image',
        );
        setState(() => isLoading = false);
      } else {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _messageController.removeListener(_onTypingChanged);
    _typingTimer?.cancel();
    socket.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(backgroundImage: NetworkImage(widget.user.img)),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.user.name,
                    style: const TextStyle(color: Colors.black, fontSize: 16)),
                if (isOtherUserTyping)
                  const Text("typing...",
                      style: TextStyle(
                          color: ColorConstants.kPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold))
                else if (widget.user.online)
                  const Text("Online",
                      style: TextStyle(color: Colors.green, fontSize: 12)),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.call, color: ColorConstants.kPrimary),
            onPressed: () => _initiateCall(isVideo: false),
          ),
          IconButton(
            icon: const Icon(Icons.videocam, color: ColorConstants.kPrimary),
            onPressed: () => _initiateCall(isVideo: true),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(15),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      bool isMe = msg.senderId == currentUserId;
                      return _buildMessageBubble(msg, isMe);
                    },
                  ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(MessageModel msg, bool isMe) {
    return GestureDetector(
      onLongPress: isMe ? () => _showUnsendDialog(msg) : null,
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: isMe
              ? const EdgeInsets.only(bottom: 10, left: 60)
              : const EdgeInsets.only(bottom: 10, right: 60),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          decoration: BoxDecoration(
            color: isMe ? ColorConstants.kPrimary : Colors.grey[300],
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(15),
              topRight: const Radius.circular(15),
              bottomLeft: Radius.circular(isMe ? 15 : 0),
              bottomRight: Radius.circular(isMe ? 0 : 15),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Display text only if it's not a direct media link
              if (msg.text.isNotEmpty && !msg.text.startsWith('http'))
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Text(
                        msg.text,
                        style: TextStyle(
                            color: isMe ? Colors.white : Colors.black87,
                            fontSize: 15),
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 5),
                      Icon(
                        Icons.done_all,
                        size: 16,
                        color: msg.isSeen ? Colors.blue : Colors.white70,
                      ),
                    ],
                  ],
                ),
              // Media Display Logic (Images, GIFs, Videos)
              if (msg.text.startsWith('http')) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Image.network(
                            msg.text,
                            width: 220,
                            height: 220,
                            fit: BoxFit.cover,
                            // GIFs are handled automatically by Image.network
                            errorBuilder: (context, e, s) => Container(
                              width: 220,
                              height: 220,
                              color: Colors.black12,
                              child: const Icon(Icons.videocam,
                                  size: 50, color: Colors.black45),
                            ),
                          ),
                          // Overlay a play button if the file extension suggests a video
                          if (msg.text.toLowerCase().contains('.mp4') ||
                              msg.text.toLowerCase().contains('.mov'))
                            const Icon(Icons.play_circle_fill,
                                color: Colors.white, size: 50),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (isMe)
                      Icon(
                        Icons.done_all,
                        size: 16,
                        color: msg.isSeen ? Colors.blue : Colors.white70,
                      ),
                  ],
                ),
                GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text("Media download started...")),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Icon(Icons.download_for_offline,
                        size: 20, color: isMe ? Colors.white70 : Colors.grey),
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                "${msg.createdAt.hour.toString().padLeft(2, '0')}:${msg.createdAt.minute.toString().padLeft(2, '0')}",
                style: TextStyle(
                  color: isMe
                      ? Colors.white.withValues(alpha: 0.7)
                      : Colors.black.withValues(alpha: 0.5),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.add_circle_outline,
                  color: ColorConstants.kPrimary),
              onPressed: _showMediaOptions,
            ),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(25),
                ),
                child: TextField(
                  controller: _messageController,
                  decoration: const InputDecoration(
                    hintText: "Type a message...",
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 20),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () {
                if (_messageController.text.trim().isNotEmpty) {
                  _sendMessage(text: _messageController.text.trim());
                }
              },
              child: const CircleAvatar(
                backgroundColor: ColorConstants.kPrimary,
                child: Icon(Icons.send, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showUnsendDialog(MessageModel msg) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Unsend message?"),
        content: const Text(
            "This will remove the message for everyone in the chat."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              socket.emit('unsend_message', {
                'messageId': msg.id,
                'conversationId': _getConversationId(),
              });
              Navigator.pop(context);
            },
            child: const Text("Unsend", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
