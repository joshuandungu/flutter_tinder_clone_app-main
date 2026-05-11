import 'package:flutter/material.dart';
import 'package:flutter_tinder_clone_app/screens/home_page_screen.dart';
import 'package:flutter_tinder_clone_app/screens/onboarding_screen.dart';
import 'package:flutter_tinder_clone_app/screens/auth_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final bool showOnboarding = prefs.getBool('showOnboarding') ?? true;
  final String? userId = prefs.getString('userId');
  runApp(MyApp(showOnboarding: showOnboarding, isLoggedIn: userId != null));
}

class MyApp extends StatelessWidget {
  final bool showOnboarding;
  final bool isLoggedIn;
  const MyApp({
    Key? key,
    required this.showOnboarding,
    required this.isLoggedIn,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tinder Clone',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.pink,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: showOnboarding
          ? const OnboardingScreen()
          : isLoggedIn
              ? HomePageScreen()
              : const AuthScreen(),
    );
  }
}
