import 'package:flutter/material.dart';
import 'package:flutter_custom_clippers/flutter_custom_clippers.dart';
import 'package:flutter_tinder_clone_app/common/color_constants.dart';
import 'package:flutter_tinder_clone_app/models/user_model.dart';
import 'package:flutter_tinder_clone_app/services/api_service.dart';
import 'package:flutter_tinder_clone_app/screens/profile_setup_screen.dart';
import 'package:flutter_tinder_clone_app/screens/auth_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_tinder_clone_app/screens/admin_dashboard_screen.dart';
import 'package:flutter_tinder_clone_app/screens/settings_screen.dart';
import 'package:image_picker/image_picker.dart';

/*
Title:AccountScreen
Purpose:AccountScreen
Created By:Kalpesh Khandla
*/

class AccountScreen extends StatefulWidget {
  final String? displayUserId;

  const AccountScreen({Key? key, this.displayUserId}) : super(key: key);

  @override
  _AccountScreenState createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  UserModel? user;
  bool isLoading = true;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    String? userId = widget.displayUserId;

    if (userId == null) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      userId = prefs.getString('userId');
      if (userId == null) {
        // If no userId is found, it means no one is logged in.
        // Redirect to AuthScreen.
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const AuthScreen()),
          );
        }
        return; // Stop further execution
      }
    }

    final profile = await ApiService.fetchUserProfile(userId);
    setState(() {
      user = profile;
      isLoading = false;
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 80,
      );

      if (pickedFile != null && user != null) {
        setState(() => isLoading = true);
        try {
          final updatedUser = await ApiService.updateProfile(
            user!.id,
            {}, // No text field changes
            [pickedFile],
          );

          setState(() {
            user = updatedUser;
            isLoading = false;
          });
        } catch (error) {
          setState(() => isLoading = false);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error.toString())),
            );
          }
        }
      }
    } catch (e) {
      setState(() => isLoading = false);
      debugPrint("Error picking image: $e");
    }
  }

  void _showImageSourceActionSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Photo Gallery / Local Storage'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToProfileSetup() {
    if (user != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ProfileSetupScreen(
            user: user!,
          ),
        ),
      ).then((value) => _loadProfile());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorConstants.kGrey.withOpacity(0.2),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : user == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Failed to load profile.\nPlease check your connection or try again.",
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () {
                          setState(() => isLoading = true);
                          _loadProfile();
                        },
                        child: const Text("Retry"),
                      )
                    ],
                  ),
                )
              : getBody(),
    );
  }

  Widget getBody() {
    var size = MediaQuery.of(context).size;
    return ClipPath(
      clipper: OvalBottomBorderClipper(),
      child: Container(
        width: size.width,
        height: size.height * 0.60,
        decoration: BoxDecoration(
          color: ColorConstants.kWhite,
          boxShadow: [
            BoxShadow(
              color: ColorConstants.kGrey.withOpacity(0.1),
              spreadRadius: 10,
              blurRadius: 10,
              // changes position of shadow
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 30, right: 30, bottom: 40),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    image: DecorationImage(
                      image: user!.img.startsWith('http')
                          ? NetworkImage(user!.img)
                          : AssetImage(user!.img) as ImageProvider,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                SizedBox(height: 15),
                Text(
                  "${user!.name}, ${user!.age}",
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      children: [
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SettingsScreen(),
                              ),
                            );
                          },
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: ColorConstants.kWhite,
                              boxShadow: [
                                BoxShadow(
                                  color: ColorConstants.kGrey.withOpacity(0.1),
                                  spreadRadius: 10,
                                  blurRadius: 15,
                                  // changes position of shadow
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.settings,
                              size: 35,
                              color: ColorConstants.kGrey.withOpacity(0.5),
                            ),
                          ),
                        ),
                        SizedBox(height: 10),
                        Text(
                          "SETTINGS",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: ColorConstants.kGrey.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: _showImageSourceActionSheet,
                            child: Container(
                              width: 85,
                              height: 85,
                              child: Stack(
                                children: [
                                  Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: [
                                          ColorConstants.primary_one,
                                          ColorConstants.primary_two,
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color:
                                              ColorConstants.kGrey.withOpacity(
                                            0.1,
                                          ),
                                          spreadRadius: 10,
                                          blurRadius: 15,
                                          // changes position of shadow
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      Icons.camera_alt,
                                      size: 45,
                                      color: ColorConstants.kWhite,
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 8,
                                    right: 0,
                                    child: Container(
                                      width: 25,
                                      height: 25,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: ColorConstants.kWhite,
                                        boxShadow: [
                                          BoxShadow(
                                            color: ColorConstants.kGrey
                                                .withOpacity(
                                              0.1,
                                            ),
                                            spreadRadius: 10,
                                            blurRadius: 15,
                                            // changes position of shadow
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: Icon(
                                          Icons.add,
                                          color: ColorConstants.kPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "ADD MEDIA",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: ColorConstants.kGrey.withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: _navigateToProfileSetup,
                      child: Column(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: ColorConstants.kWhite,
                              boxShadow: [
                                BoxShadow(
                                  color: ColorConstants.kGrey.withOpacity(0.1),
                                  spreadRadius: 10,
                                  blurRadius: 15,
                                  // changes position of shadow
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.edit,
                              size: 35,
                              color: ColorConstants.kGrey.withOpacity(0.5),
                            ),
                          ),
                          SizedBox(height: 10),
                          Text(
                            "EDIT INFO",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: ColorConstants.kGrey.withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                if (user!.role == 'admin')
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AdminDashboardScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: const Text(
                        "ADMIN DASHBOARD",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ElevatedButton(
                  onPressed: () async {
                    final SharedPreferences prefs =
                        await SharedPreferences.getInstance();
                    await prefs.clear();
                    if (mounted) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AuthScreen(),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ColorConstants.kPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: const Text(
                    "LOG OUT",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: size.width,
                  height: 1,
                  color: ColorConstants.kGrey.withOpacity(0.3),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: user!.online
                            ? ColorConstants.kGreen
                            : ColorConstants.kGrey,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      user!.online ? "Online" : "Offline",
                      style: TextStyle(
                        color: ColorConstants.kGrey.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
