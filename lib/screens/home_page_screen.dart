import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter_tinder_clone_app/common/color_constants.dart';
import 'package:flutter_tinder_clone_app/screens/account_screen.dart';
import 'package:flutter_tinder_clone_app/screens/chat_screen.dart';
import 'package:flutter_tinder_clone_app/screens/explore_screen.dart';
import 'package:flutter_tinder_clone_app/screens/like_screen.dart';
import 'package:flutter_tinder_clone_app/screens/notifications_screen.dart';

/*
Title:HomePageScreen
Purpose:HomePageScreen
Created By:Kalpesh Khandla
*/

class HomePageScreen extends StatefulWidget {
  @override
  _HomePageScreenState createState() => _HomePageScreenState();
}

class _HomePageScreenState extends State<HomePageScreen> {
  int pageIndex = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    return IndexedStack(
      index: pageIndex,
      children: [
        ExploreScreen(),
        LikesScreen(),
        ChatScreen(),
        const NotificationsScreen(),
        AccountScreen()
      ],
    );
  }

  PreferredSizeWidget _buildAppBar() {
    List<Map<String, String>> bottomItems = [
      {
        "icon": pageIndex == 0
            ? "assets/images/explore_active_icon.svg"
            : "assets/images/explore_icon.svg",
        "label": "Explore"
      },
      {
        "icon": pageIndex == 1
            ? "assets/images/likes_active_icon.svg"
            : "assets/images/likes_icon.svg",
        "label": "Likes"
      },
      {
        "icon": pageIndex == 2
            ? "assets/images/chat_active_icon.svg"
            : "assets/images/chat_icon.svg",
        "label": "Chat"
      },
      {
        "icon": pageIndex == 3
            ? "assets/images/chat_active_icon.svg" // TODO: Add notification_active_icon.svg
            : "assets/images/chat_icon.svg",
        "label": "Alerts"
      },
      {
        "icon": pageIndex == 4
            ? "assets/images/account_active_icon.svg"
            : "assets/images/account_icon.svg",
        "label": "Profile"
      },
    ];
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      title: Padding(
        padding: const EdgeInsets.only(left: 10, right: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(bottomItems.length, (index) {
            return Expanded(
              child: InkWell(
                onTap: () {
                  setState(() {
                    pageIndex = index;
                  });
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      bottomItems[index]["icon"]!,
                      height: 24,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      bottomItems[index]["label"]!,
                      style: TextStyle(
                        fontSize: 10,
                        color: pageIndex == index
                            ? ColorConstants.kPrimary
                            : ColorConstants.kGrey,
                        fontWeight: pageIndex == index
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
