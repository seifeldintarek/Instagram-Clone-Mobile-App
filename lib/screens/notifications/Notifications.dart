import 'package:flutter/material.dart';
import 'package:instaclone/screens/start/Widget.dart';

class Notifications extends StatefulWidget {
  const Notifications({super.key});

  @override
  State<Notifications> createState() => _NotificationsState();
}

class _NotificationsState extends State<Notifications> {

String? uid ;

@override
  void initState() {
    // TODO: implement initState
    uid = getuid();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

    );
  }
}