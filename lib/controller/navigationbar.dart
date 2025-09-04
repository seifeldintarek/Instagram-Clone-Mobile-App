import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/home/Home.dart';
import 'package:instaclone/screens/navigationbar/widget.dart';
import 'package:instaclone/screens/notifications/widget.dart';
import 'package:instaclone/screens/posts/AddPost.dart';
import 'package:instaclone/screens/posts/cameracapture.dart';
import 'package:instaclone/screens/profile/myprofile/MyProfile.dart';
import 'package:instaclone/screens/notifications/Notifications.dart';
import 'package:instaclone/screens/search/Search.dart';
import 'package:instaclone/screens/start/Widget.dart';

class Navbar extends StatefulWidget {
  const Navbar({super.key});

  @override
  State<Navbar> createState() => _MyWidgetState();
}

class _MyWidgetState extends State<Navbar> {
  int current_ind = 0;

  void ONTAP(int index) async {
    if (index == 2) {
      // Request camera access before navigating to CameraCaptureScreen
      final hasAccess = await requestCameraAccess();
      if (!hasAccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Camera is not granted to take photos.')),
        );
        return;
      }
      final imageFile = await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CameraCaptureScreen()),
      );

      if (imageFile != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AddPost(filePath: imageFile.path),
          ),
        );
      }
    } else {
      setState(() {
        current_ind = index;
      });
    }
  }

  void notify() async {
    await registerDevice();
    await subscribeToPush();
    await startListeningForNotifications();
  }

  List<Widget> screens = [
    Home(),
    SearchAndExplore(),
    CameraCaptureScreen(),
    NotificationsScreen(),
    Myprofile(),
  ];

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    notify();
  }

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    return Scaffold(
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Reused.default_ColorII,
        selectedIconTheme: IconThemeData(size: 20),
        currentIndex: current_ind,
        onTap: ONTAP,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.bold),
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.bold),
        selectedItemColor: Colors.brown,
        unselectedItemColor: Colors.black,
        iconSize: 20,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home, color: Reused.defaultColor(context)),
            label: "Home",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search, color: Reused.defaultColor(context)),
            label: "Explore",
          ),
          BottomNavigationBarItem(
            icon: Icon(
              Icons.add_box_sharp,
              color: Reused.defaultColor(context),
            ),

            label: "Add",
          ),
          BottomNavigationBarItem(
            icon: Icon(
              Icons.favorite_border,
              color: Reused.defaultColor(context),
            ),
            label: "Notifications",
          ),
          BottomNavigationBarItem(
            icon: buildBottomBarProfileIcon(),
            label: "MyProfile",
          ),
        ],
      ),

      body: screens[current_ind],
    );
  }
}

Widget buildBottomBarProfileIcon() {
  return StreamBuilder<DocumentSnapshot>(
    stream:
        FirebaseFirestore.instance
            .collection('users')
            .doc(FirebaseAuth.instance.currentUser!.uid)
            .snapshots(),
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return const CircleAvatar(
          radius: 14,
          backgroundImage: AssetImage(
            'assets/images/anonymus.jpg',
          ), // fallback asset
        );
      }

      final userData = snapshot.data!.data() as Map<String, dynamic>;
      final imageUrl = userData['ProfilePicture'];

      if (imageUrl == null || imageUrl.trim().isEmpty) {
        return const CircleAvatar(
          radius: 14,
          backgroundImage: AssetImage('assets/images/anonymus.jpg'),
        );
      }

      final updatedUrl = '$imageUrl?t=${DateTime.now().millisecondsSinceEpoch}';

      return CircleAvatar(
        radius: 14,
        backgroundImage: NetworkImage(updatedUrl),
      );
    },
  );
}
