class UserModel {
  final String id;
  final String name;
  final String firstName;
  final String lastName;
  final String email;
  final String username;
  final List<String> images;
  final String age;
  final List<String> likes;
  final List<String> interests;
  final List<String> hobbies;
  final String lookingFor;
  final String location;
  final String work;
  final String gender;
  final String interestedIn;
  final bool online;
  final bool story;
  final String role;

  UserModel({
    required this.id,
    required this.name,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.username,
    required this.images,
    required this.age,
    required this.likes,
    this.interests = const [],
    this.hobbies = const [],
    this.lookingFor = '',
    this.location = '',
    this.work = '',
    this.gender = '',
    this.interestedIn = '',
    this.online = false,
    this.story = false,
    this.role = 'user',
  });

  /// Returns the primary profile image (the first image in the list)
  String get img =>
      images.isNotEmpty ? images.first : 'assets/images/profile.png';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      email: json['email'] ?? '',
      username: json['username'] ?? '',
      images: (json['images'] as List? ??
              (json['img'] != null ? [json['img']] : []))
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList(),
      age: json['age']?.toString() ?? '',
      likes: List<String>.from(json['likes'] ?? []),
      interests: List<String>.from(json['interests'] ?? []),
      hobbies: List<String>.from(json['hobbies'] ?? []),
      lookingFor: json['lookingFor'] ?? '',
      location: json['location'] ?? '',
      work: json['work'] ?? '',
      gender: json['gender'] ?? '',
      interestedIn: json['interestedIn'] ?? '',
      online: json['online'] ?? false,
      story: json['story'] ?? false,
      role: json['role'] ?? 'user',
    );
  }
}
