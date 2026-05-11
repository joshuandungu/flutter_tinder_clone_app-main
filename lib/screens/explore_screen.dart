import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter_tinder_clone_app/common/color_constants.dart';
import 'package:flutter_tinder_clone_app/data/icons.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:flutter_tinder_clone_app/models/user_model.dart';
import 'package:flutter_tinder_clone_app/screens/profile_detail_screen.dart';
import 'package:flutter_tinder_clone_app/screens/auth_screen.dart';
import 'package:flutter_tinder_clone_app/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/*
Title:ExploreScreen
Purpose:ExploreScreen
Created By:Kalpesh Khandla
*/

class ExploreScreen extends StatefulWidget {
  @override
  _ExploreScreenState createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen>
    with TickerProviderStateMixin {
  late CardSwiperController controller;

  List<UserModel> itemsTemp = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    controller = CardSwiperController();
    _loadData();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? userId = prefs.getString('userId');

    if (userId == null) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AuthScreen()),
        );
      }
      return;
    }

    final users = await ApiService.fetchExploreUsers(userId!);
    if (mounted) {
      setState(() {
        itemsTemp = users;
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorConstants.kWhite,
      body: isLoading ? Center(child: CircularProgressIndicator()) : getBody(),
      bottomSheet: getBottomSheet(),
    );
  }

  Widget getBody() {
    final size = MediaQuery.of(context).size;

    return Padding(
      padding: const EdgeInsets.only(bottom: 110),
      child: Container(
        height: size.height,
        child: itemsTemp.isEmpty
            ? const Center(
                child: Text(
                  "No more users nearby!",
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
              )
            : CardSwiper(
                key: ValueKey(itemsTemp.length),
                controller: controller,
                cardsCount: itemsTemp.length,
                cardBuilder: (
                  context,
                  index,
                  horizontalThreshold,
                  verticalThreshold,
                ) =>
                    Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: ColorConstants.kBlack.withOpacity(0.3),
                        blurRadius: 5,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Stack(
                      children: [
                        SizedBox(
                          width: size.width,
                          height: size.height,
                          child: PageView.builder(
                            itemCount: (itemsTemp[index].images != null &&
                                    itemsTemp[index].images.isNotEmpty)
                                ? itemsTemp[index].images.length
                                : 1,
                            itemBuilder: (context, imgIndex) {
                              final imageUrl =
                                  (itemsTemp[index].images != null &&
                                          itemsTemp[index].images.isNotEmpty)
                                      ? itemsTemp[index].images[imgIndex]
                                      : itemsTemp[index]
                                          .img; // Fallback to primary img
                              return Image(
                                image: imageUrl.startsWith('http')
                                    ? NetworkImage(imageUrl)
                                    : AssetImage(imageUrl) as ImageProvider,
                                fit: BoxFit.cover,
                              );
                            },
                          ),
                        ),
                        Container(
                          width: size.width,
                          height: size.height,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                ColorConstants.kBlack.withOpacity(0.25),
                                ColorConstants.kBlack.withOpacity(0),
                              ],
                              end: Alignment.topCenter,
                              begin: Alignment.bottomCenter,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(15),
                                child: Row(
                                  children: [
                                    Container(
                                      width: size.width * 0.72,
                                      child: Column(
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                itemsTemp[index].name,
                                                style: TextStyle(
                                                  color: ColorConstants.kWhite,
                                                  fontSize: 24,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              SizedBox(width: 10),
                                              Text(
                                                itemsTemp[index].age.toString(),
                                                style: TextStyle(
                                                  color: ColorConstants.kWhite,
                                                  fontSize: 22,
                                                ),
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Container(
                                                width: 10,
                                                height: 10,
                                                decoration: BoxDecoration(
                                                  color: ColorConstants.kGreen,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              SizedBox(width: 10),
                                              Text(
                                                "Recently Active",
                                                style: TextStyle(
                                                  color: ColorConstants.kWhite,
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: 15),
                                          Wrap(
                                            spacing: 0,
                                            runSpacing: 8,
                                            children: List.generate(
                                              itemsTemp[index]
                                                      .interests
                                                      ?.length ??
                                                  0,
                                              (indexLikes) {
                                                if (indexLikes == 0) {
                                                  return Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                      right: 8,
                                                    ),
                                                    child: Container(
                                                      decoration: BoxDecoration(
                                                        border: Border.all(
                                                          color: ColorConstants
                                                              .kWhite,
                                                          width: 2,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(
                                                          30,
                                                        ),
                                                        color: ColorConstants
                                                            .kWhite
                                                            .withOpacity(0.4),
                                                      ),
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .only(
                                                          top: 3,
                                                          bottom: 3,
                                                          left: 10,
                                                          right: 10,
                                                        ),
                                                        child: Text(
                                                          itemsTemp[index]
                                                                  .interests[
                                                              indexLikes],
                                                          style: TextStyle(
                                                            color:
                                                                ColorConstants
                                                                    .kWhite,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                }
                                                return Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                    right: 8,
                                                  ),
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        30,
                                                      ),
                                                      color: ColorConstants
                                                          .kWhite
                                                          .withOpacity(0.2),
                                                    ),
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                        top: 3,
                                                        bottom: 3,
                                                        left: 10,
                                                        right: 10,
                                                      ),
                                                      child: Text(
                                                        itemsTemp[index]
                                                                .interests[
                                                            indexLikes],
                                                        style: TextStyle(
                                                          color: ColorConstants
                                                              .kWhite,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  ProfileDetailScreen(
                                                      user: itemsTemp[index]),
                                            ),
                                          );
                                        },
                                        child: Container(
                                          width: size.width * 0.2,
                                          child: Center(
                                            child: Icon(
                                              Icons.info,
                                              color: ColorConstants.kWhite,
                                              size: 28,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                onSwipe: (previousIndex, currentIndex, direction) async {
                  String action = 'pass';
                  if (direction == CardSwiperDirection.right) {
                    action = 'like';
                  } else if (direction == CardSwiperDirection.top) {
                    action = 'superlike';
                  }

                  bool isMatch = await ApiService.swipeUser(
                    itemsTemp[previousIndex].id,
                    action,
                  );

                  // Check if the widget is still in the tree before showing UI notifications
                  if (isMatch && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          "It's a Match with ${itemsTemp[previousIndex].name}!",
                        ),
                      ),
                    );
                  }
                  return true;
                },
              ),
      ),
    );
  }

  Widget getBottomSheet() {
    var size = MediaQuery.of(context).size;
    return Container(
      width: size.width,
      height: 120,
      decoration: BoxDecoration(color: ColorConstants.kWhite),
      child: Padding(
        padding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(item_icons.length, (index) {
            return GestureDetector(
              onTap: () {
                // Prevent swiping if the list is empty or still loading
                if (itemsTemp.isEmpty || isLoading) return;

                if (index == 0) {
                  // Refresh logic
                  setState(() => isLoading = true);
                  _loadData();
                } else if (index == 1) {
                  controller.swipe(CardSwiperDirection.left);
                } else if (index == 2) {
                  controller.swipe(CardSwiperDirection.top);
                } else if (index == 3) {
                  controller.swipe(CardSwiperDirection.right);
                } else if (index == 4) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Profile Boosted!")),
                  );
                }
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: item_icons[index]['size'],
                    height: item_icons[index]['size'],
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ColorConstants.kWhite,
                      boxShadow: [
                        BoxShadow(
                          color: ColorConstants.kBlack.withOpacity(0.1),
                          spreadRadius: 5,
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Center(
                      child: SvgPicture.asset(
                        item_icons[index]['icon'],
                        width: item_icons[index]['icon_size'],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    index == 0
                        ? "Refresh"
                        : index == 1
                            ? "Pass"
                            : index == 2
                                ? "Super Like"
                                : index == 3
                                    ? "Like"
                                    : "Boost",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: ColorConstants.kBlack.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}
