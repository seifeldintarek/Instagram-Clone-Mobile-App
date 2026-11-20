import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/login/Widget.dart';
import 'package:instaclone/screens/register/Register.dart';
import 'package:instaclone/l10n/app_localizations.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _SignupState();
}

class _SignupState extends State<Login> {
  TextEditingController email = TextEditingController();
  TextEditingController password = TextEditingController();

  bool isVisible = false;

  void setloadingoff() {
    setState(() {
      isVisible = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.sizeOf(context).height,
        screenWidth = MediaQuery.sizeOf(context).width;
    return Scaffold(
      backgroundColor: Reused.backgroundColor(context),

      body: Stack(
        children: [
          SizedBox(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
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

                      SizedBox(height: screenHeight * 0.015),
                      Reused.Text_Field(
                        AppLocalizations.of(context)!.email,
                        10,
                        email,
                      ),
                      SizedBox(height: screenHeight * 0.015),
                      Reused.Password_Field("Password", 10, password),

                      SizedBox(height: screenHeight * 0.015),

                      Reused.App_Button(
                        context,
                        "Login",
                        () {
                          setState(() {
                            isVisible = true;
                          });
                          login(context, email, password, setloadingoff);
                        },
                        screenHeight * 0.06,
                        screenWidth,
                        20,
                        Reused.default_ColorII,
                        15,
                      ),

                      SizedBox(height: screenHeight * 0.015),

                      Text.rich(
                        TextSpan(
                          text: "First time? ",
                          style: TextStyle(
                            color: Reused.defaultColor(context),
                            fontSize: 15,
                          ),
                          children: [
                            TextSpan(
                              text: "Register",
                              style: TextStyle(
                                color: Reused.defaultColor(context),
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                decoration:
                                    TextDecoration.underline, // optional
                              ),
                              recognizer:
                                  TapGestureRecognizer()
                                    ..onTap = () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => Register(),
                                        ),
                                      );
                                    },
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: screenHeight * .05),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          InkWell(
                            onTap: () async {
                              setState(() {
                                isVisible = true;
                              });
                              await signInWithGoogleAndRegister(
                                context,
                                setloadingoff,
                              );
                            },
                            child: Container(
                              height: 45,
                              width: 45,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                image: DecorationImage(
                                  image: AssetImage("assets/images/google.png"),
                                ),
                              ),
                            ),
                          ),

                          SizedBox(width: screenWidth * .05),

                          InkWell(
                            onTap: () async {
                              setState(() {
                                isVisible = true;
                              });
                              await signInWithFacebookAndRegister(
                                context,
                                setloadingoff,
                              );
                            },
                            child: Container(
                              height: 45,
                              width: 45,
                              decoration: BoxDecoration(
                                color: Colors.blue,
                                shape: BoxShape.circle,
                                image: DecorationImage(
                                  image: AssetImage(
                                    "assets/images/facebook.jpg",
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          Visibility(
            visible: isVisible,
            child: Center(
              child: CircularProgressIndicator(
                backgroundColor: Reused.defaultColor(context),
                color: Colors.green,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
