import 'package:flutter/material.dart';
import 'package:flutter_tinder_clone_app/services/api_service.dart';
import 'package:flutter_tinder_clone_app/common/color_constants.dart';
import 'package:flutter_tinder_clone_app/screens/auth_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _allowNotifications = true;
  List<dynamic> _appInfo = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final notifications = await ApiService.getNotificationPreference();
    final info = await ApiService.fetchCategories(type: 'app_info');
    if (mounted) {
      setState(() {
        _allowNotifications = notifications;
        _appInfo = info;
        _isLoading = false;
      });
    }
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("About App"),
        content: _appInfo.isEmpty
            ? const Text("No application information available.")
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _appInfo
                      .map((info) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Text("${info['name']}: ${info['value']}"),
                          ))
                      .toList(),
                ),
              ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Close"))
        ],
      ),
    );
  }

  void _showThemePickerDialog() {
    final List<Color> availableColors = [
      const Color(0xFFfe3c72), // Default Tinder Pink
      Colors.blue,
      Colors.green,
      Colors.deepPurple,
      Colors.orange,
      Colors.teal,
      Colors.indigo,
      Colors.redAccent,
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Personalize Theme Color"),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: availableColors.length,
            itemBuilder: (context, index) => GestureDetector(
              onTap: () async {
                await ApiService.setThemeColorPreference(
                    availableColors[index].value);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            "Theme color updated! Please restart the app to see changes.")),
                  );
                }
              },
              child: CircleAvatar(backgroundColor: availableColors[index]),
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteAccount() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Account?"),
        content: const Text(
            "This action is permanent and cannot be undone. All your matches and messages will be lost."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              final userId = prefs.getString('userId');
              if (userId != null) {
                final success = await ApiService.deleteAccount(userId);
                if (success) {
                  await prefs.clear();
                  if (mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const AuthScreen()),
                      (route) => false,
                    );
                  }
                }
              }
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text("Settings"),
          backgroundColor: ColorConstants.kPrimary),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text("About App"),
                    onTap: _showAboutDialog),
                ListTile(
                    leading: const Icon(Icons.color_lens_outlined),
                    title: const Text("Change Theme Color"),
                    onTap: _showThemePickerDialog),
                SwitchListTile(
                    secondary: const Icon(Icons.notifications_active_outlined),
                    title: const Text("Allow Notifications"),
                    value: _allowNotifications,
                    onChanged: (val) async {
                      await ApiService.setNotificationPreference(val);
                      setState(() => _allowNotifications = val);
                    }),
                const Divider(),
                ListTile(
                    leading:
                        const Icon(Icons.delete_forever, color: Colors.red),
                    title: const Text("Delete Account",
                        style: TextStyle(color: Colors.red)),
                    onTap: _confirmDeleteAccount),
              ],
            ),
    );
  }
}
