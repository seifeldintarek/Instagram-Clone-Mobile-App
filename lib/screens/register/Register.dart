import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/login/Widget.dart';
import 'package:instaclone/screens/register/Widget.dart';
import 'package:instaclone/l10n/app_localizations.dart';

class Register extends StatefulWidget {
  const Register({super.key});

  @override
  State<Register> createState() => _SignupState();
}

class _SignupState extends State<Register> {
  bool isVisible = false;
  TextEditingController email = TextEditingController();
  TextEditingController username = TextEditingController();
  TextEditingController password = TextEditingController();

  void setLoading(bool value) {
    setState(() {
      isVisible = value;
    });
  }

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

      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: Reused.defaultColor(context),
          ),
        ),
      ),

      body: Stack(
        children: [
          Padding(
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
                      AppLocalizations.of(context)!.username,
                      10,
                      username,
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
                      "Register",
                      () {
                        register(
                          context,
                          username,
                          email,
                          password,
                          setLoading,
                        );
                      },
                      screenHeight * 0.06,
                      screenWidth,
                      20,
                      Reused.default_ColorII,
                      15,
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
                              color: Reused.backgroundColor(context),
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
                                image: AssetImage("assets/images/facebook.jpg"),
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

          Visibility(
            visible: isVisible,
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 6,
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
