import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/start/widget.dart';
import 'package:instaclone/l10n/app_localizations.dart';

class Splash extends StatefulWidget {
  const Splash({super.key});

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  FirebaseAuth auth = FirebaseAuth.instance;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      startNavigate(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.sizeOf(context).height,
        screenWidth = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: Reused.backgroundColor(context),

      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              AppLocalizations.of(context)!.instagram,
              style: TextStyle(
                fontSize: 40,
                fontFamily: "Billiardo",
                color: Reused.defaultColor(context),
              ),
            ),
            SizedBox(height: screenHeight * 0.02),
            Image.asset(
              "assets/images/instaIcon.png",
              height: screenHeight * 0.2,
              width: screenWidth * 0.4,
            ),
          ],
        ),
      ),
    );
  }
}
