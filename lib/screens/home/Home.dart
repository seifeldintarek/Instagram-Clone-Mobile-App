import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/login/Login.dart';
import 'package:instaclone/screens/start/Widget.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  String? uid;

  @override
  void initState() {
    // TODO: implement initState
    uid = getuid();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Center(
            child: Reused.App_Button(
              context,
              "register",
              () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => Login()),
              ),
              20,
              20,
              20,
              Reused.default_ColorII,
              20,
            ),
          ),
        ],
      ),
    );
  }
}
