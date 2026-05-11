import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_tinder_clone_app/models/user_model.dart';
import 'package:flutter_tinder_clone_app/models/message_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http_parser/http_parser.dart';

class ApiService {
  // Pro-tip: Replace with your machine's local IP (e.g., 192.168.1.5)
  // or 10.0.2.2 for the Android Emulator.
  static const String _baseUrl = 'http://10.199.85.91:3000/api';

  static Future<Map<String, String>> _getHeaders() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<List<UserModel>> fetchExploreUsers(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/users/explore'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        try {
          return data.map((user) => UserModel.fromJson(user)).toList();
        } catch (mapError) {
          debugPrint("Mapping Error in fetchExploreUsers: $mapError");
          return [];
        }
      } else {
        debugPrint(
            'Server Error: ${response.statusCode} Body: ${response.body}');
      }
      return [];
    } catch (e) {
      debugPrint("Error fetching users: $e");
      return [];
    }
  }

  static Future<UserModel?> fetchUserProfile(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/users/$userId'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        return UserModel.fromJson(json.decode(response.body));
      } else {
        debugPrint('Server Error (${response.statusCode}): ${response.body}');
      }
    } catch (e) {
      debugPrint("Error fetching profile: $e");
    }
    return null;
  }

  static Future<List<UserModel>> fetchMatches(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/users/matches/$userId'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        return data.map((user) => UserModel.fromJson(user)).toList();
      }
    } catch (e) {
      debugPrint("Error fetching matches: $e");
    }
    return [];
  }

  static Future<List<MessageModel>> fetchMessages(String targetId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/users/messages/$targetId'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        return data.map((msg) => MessageModel.fromJson(msg)).toList();
      }
    } catch (e) {
      debugPrint("Error fetching messages: $e");
    }
    return [];
  }

  static Future<List<dynamic>> fetchConversations() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/users/conversations'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      debugPrint("Error fetching conversations: $e");
    }
    return [];
  }

  static Future<bool> sendMessage(Map<String, dynamic> messageData) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/users/messages'),
        headers: await _getHeaders(),
        body: json.encode(messageData),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint("Error saving message: $e");
      return false;
    }
  }

  static Future<UserModel?> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/users/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', data['token']);
        await prefs.setString('role', data['user']['role'] ?? 'user');
        await prefs.setString('userId', data['user']['_id']);
        return UserModel.fromJson(data['user']);
      }
    } catch (e) {
      debugPrint("Error logging in: $e");
    }
    return null;
  }

  static Future<UserModel?> register(Map<String, String> data) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/users/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(data),
      );
      if (response.statusCode == 201) {
        return UserModel.fromJson(json.decode(response.body));
      }
    } catch (e) {
      debugPrint("Error registering: $e");
    }
    return null;
  }

  static Future<UserModel?> updateProfile(
      String userId, Map<String, dynamic> data, List<XFile> images) async {
    String? lastError;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? token = prefs.getString('token');
      var request =
          http.MultipartRequest('PATCH', Uri.parse('$_baseUrl/users/$userId'));
      if (token != null) request.headers['Authorization'] = 'Bearer $token';

      data.forEach((key, value) {
        if (value == null) return; // Don't send null fields

        request.fields[key] =
            value is List ? json.encode(value) : value.toString();
      });

      for (var image in images) {
        // Read bytes instead of path to ensure Web compatibility
        final bytes = await image.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          'images',
          bytes,
          filename: image.name,
          contentType: MediaType('image', 'jpeg'),
        ));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return UserModel.fromJson(json.decode(response.body));
      } else {
        final Map<String, dynamic> errorBody = json.decode(response.body);
        lastError =
            errorBody['message'] ?? "Server Error ${response.statusCode}";
        debugPrint("Upload Failed: $lastError");
      }
    } catch (e) {
      lastError = "Connection refused. Check your IP and Server status.";
      debugPrint("Exception: $e");
    }
    throw lastError ?? "Unknown error occurred";
  }

  static Future<bool> swipeUser(
    String targetId,
    String action,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/users/swipe'),
        headers: await _getHeaders(),
        body: json.encode({
          'targetId': targetId,
          'action': action,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body)['isMatch'] ?? false;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  static Future<List<UserModel>> fetchWhoLikedMe() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/users/who-liked-me'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        return data.map((user) => UserModel.fromJson(user)).toList();
      }
    } catch (e) {
      debugPrint("Error fetching likes: $e");
    }
    return [];
  }

  // --- Admin Dashboard Services ---

  static Future<List<dynamic>> fetchAllUsers() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/admin/users'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) return json.decode(response.body);
      debugPrint(
          "Admin Error Status: ${response.statusCode} Body: ${response.body}");
    } catch (e) {
      debugPrint("Admin Exception: $e");
    }
    return [];
  }

  static Future<List<dynamic>> fetchCategories({String? type}) async {
    try {
      String url = '$_baseUrl/admin/categories';
      if (type != null) url += '?type=$type';

      final response = await http.get(
        Uri.parse(url),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) return json.decode(response.body);
      debugPrint("Category Fetch Error Status: ${response.statusCode}");
    } catch (e) {
      debugPrint("Category Fetch Exception: $e");
    }
    return [];
  }

  static Future<bool> adminDeleteUser(String id) async {
    try {
      final response = await http.delete(Uri.parse('$_baseUrl/admin/users/$id'),
          headers: await _getHeaders());
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> addCategory(Map<String, dynamic> categoryData) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/admin/categories'),
        headers: await _getHeaders(),
        body: json.encode(categoryData),
      );
      return response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> adminUpdateUserStatus(String id, String status) async {
    try {
      final response = await http.patch(
        Uri.parse('$_baseUrl/admin/users/$id/status'),
        headers: await _getHeaders(),
        body: json.encode({'status': status}),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> updateCategory(
      String id, Map<String, dynamic> data) async {
    try {
      final response = await http.patch(
          Uri.parse('$_baseUrl/admin/categories/$id'),
          headers: await _getHeaders(),
          body: json.encode(data));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> deleteCategory(String id) async {
    final response = await http.delete(
        Uri.parse('$_baseUrl/admin/categories/$id'),
        headers: await _getHeaders());
    return response.statusCode == 200;
  }

  static Future<void> setThemeColorPreference(int colorValue) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme_color_preference', colorValue);
  }

  static Future<int?> getThemeColorPreference() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getInt('theme_color_preference');
  }

  static Future<bool> deleteAccount(String userId) async {
    try {
      final response = await http.delete(
        Uri.parse('$_baseUrl/users/$userId'),
        headers: await _getHeaders(),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<void> setNotificationPreference(bool enabled) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('allow_notifications', enabled);
  }

  static Future<bool> getNotificationPreference() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool('allow_notifications') ?? true;
  }

  static Future<List<dynamic>> fetchNotifications() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/users/notifications/all'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) return json.decode(response.body);
    } catch (e) {
      debugPrint("Error fetching notifications: $e");
    }
    return [];
  }

  static Future<String?> uploadChatMedia(XFile file) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? token = prefs.getString('token');
      var request = http.MultipartRequest(
          'POST', Uri.parse('$_baseUrl/users/chat/media'));
      if (token != null) request.headers['Authorization'] = 'Bearer $token';

      final bytes = await file.readAsBytes();
      request.files.add(http.MultipartFile.fromBytes(
        'images', // Backend expects 'images' key from multer array
        bytes,
        filename: file.name,
      ));

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      if (response.statusCode == 201) return json.decode(response.body)['url'];
    } catch (e) {
      debugPrint("Chat Media Upload Error: $e");
    }
    return null;
  }
}
