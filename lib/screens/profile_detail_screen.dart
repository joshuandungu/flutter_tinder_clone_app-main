import 'package:flutter/material.dart';
import 'package:flutter_tinder_clone_app/common/color_constants.dart';
import 'package:flutter_tinder_clone_app/models/user_model.dart';
import 'package:flutter_tinder_clone_app/screens/individual_chat_screen.dart';

class ProfileDetailScreen extends StatelessWidget {
  final UserModel user;

  const ProfileDetailScreen({Key? key, required this.user}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: ColorConstants.kWhite,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: CircleAvatar(
            backgroundColor: Colors.black.withOpacity(0.3),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Carousel
            SizedBox(
              width: size.width,
              height: size.height * 0.6,
              child: PageView.builder(
                itemCount: user.images.isNotEmpty ? user.images.length : 1,
                itemBuilder: (context, index) {
                  return Image.network(
                    user.images.isNotEmpty
                        ? user.images[index]
                        : 'assets/images/profile.png',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Image.asset(
                      'assets/images/profile.png',
                      fit: BoxFit.cover,
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        "${user.name}, ${user.age}",
                        style: const TextStyle(
                            fontSize: 28, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 10),
                      if (user.online)
                        Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                              color: Colors.green, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                  if (user.work.isNotEmpty)
                    _buildInfoRow(Icons.work_outline, user.work),
                  if (user.location.isNotEmpty)
                    _buildInfoRow(Icons.location_on_outlined, user.location),
                  const Divider(height: 40),
                  const Text("About",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(
                    user.lookingFor.isNotEmpty
                        ? user.lookingFor
                        : "No bio provided.",
                    style: const TextStyle(fontSize: 16, color: Colors.black87),
                  ),
                  const SizedBox(height: 30),
                  if (user.interests.isNotEmpty) ...[
                    const Text("Interests",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            user.interests.map((e) => _buildChip(e)).toList()),
                    const SizedBox(height: 30),
                  ],
                  if (user.hobbies.isNotEmpty) ...[
                    const Text("Hobbies",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            user.hobbies.map((e) => _buildChip(e)).toList()),
                  ],
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                IndividualChatScreen(user: user),
                          ),
                        );
                      },
                      icon: const Icon(Icons.chat_bubble_outline,
                          color: Colors.white),
                      label: const Text(
                        "START CONVERSATION",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorConstants.kPrimary,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25)),
                      ),
                    ),
                  ),
                  const SizedBox(
                      height: 100), // Space for bottom buttons if added later
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 10),
          Text(text, style: TextStyle(fontSize: 16, color: Colors.grey[700])),
        ],
      ),
    );
  }

  Widget _buildChip(String label) {
    return Chip(
      label: Text(label),
      labelStyle: const TextStyle(
          color: ColorConstants.kPrimary, fontWeight: FontWeight.w600),
      backgroundColor: ColorConstants.kPrimary.withOpacity(0.1),
      side: const BorderSide(color: ColorConstants.kPrimary),
    );
  }
}
