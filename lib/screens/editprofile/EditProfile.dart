import 'dart:io';

import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/editprofile/Widget.dart';
import 'package:instaclone/screens/start/widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:instaclone/l10n/app_localizations.dart';

//images

class Editprofile extends StatefulWidget {
  const Editprofile({super.key});

  @override
  State<Editprofile> createState() => _ProfileState();
}

class _ProfileState extends State<Editprofile> {
  String? uid = getuid();

  TextEditingController? nameCtrl,
      usernameCtrl,
      websiteCtrl,
      bioCtrl,
      emailCtrl,
      phoneCtrl,
      genderCtrl;
  late final data;

  String nameHint = 'Name';
  String usernameHint = 'Username';
  String websiteHint = 'Website';
  String bioHint = 'Bio';
  String emailHint = 'Email';
  String phoneHint = 'Phone';
  String genderHint = 'Gender';

  String profilePicture = "assets/images/anonymus.jpg";

  @override
  void initState() {
    super.initState();
    //  supa = Supabase.instance.client;
    profilePicture = "assets/images/anonymus.jpg";
    _loadUserData(); // Call async function separately
  }

  @override
  void dispose() {
    nameCtrl?.dispose();
    usernameCtrl?.dispose();
    websiteCtrl?.dispose();
    bioCtrl?.dispose();
    emailCtrl?.dispose();
    phoneCtrl?.dispose();
    genderCtrl?.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    try {
      String? uid = getuid();

      // 1️⃣ Load Firestore data
      data = await getUserData(uid);

      nameHint = data?['Name'] as String? ?? 'Name';
      usernameHint = data?['Username'] as String? ?? 'Username';
      websiteHint = data?['Website'] as String? ?? 'Website';
      bioHint = data?['Bio'] as String? ?? 'Bio';
      emailHint = data?['Email'] as String? ?? 'Email';
      phoneHint = data?['Phone'] as String? ?? 'Phone';
      genderHint = data?['Gender'] as String? ?? 'Gender';

      nameCtrl = TextEditingController(text: nameHint);
      usernameCtrl = TextEditingController(text: usernameHint);
      websiteCtrl = TextEditingController(text: websiteHint);
      bioCtrl = TextEditingController(text: bioHint);
      emailCtrl = TextEditingController(text: emailHint);
      phoneCtrl = TextEditingController(text: phoneHint);
      genderCtrl = TextEditingController(text: genderHint);

      // 2️⃣ Try loading image from Supabase
      final supabase = Supabase.instance.client;
      final bucket = supabase.storage.from('pp');
      final fileName = '$uid.jpg';

      final objects = await bucket.list(path: '');
      final supabaseImageExists = objects.any((o) => o.name == fileName);

      if (supabaseImageExists) {
        profilePicture = bucket.getPublicUrl(fileName);
      } else {
        // 3️⃣ Fallback to Firestore ProfilePicture if exists
        final fireUrl = data?['ProfilePicture'] as String?;
        profilePicture =
            (fireUrl != null && fireUrl.trim().isNotEmpty)
                ? fireUrl
                : Reused.defaultImage;
      }

      if (mounted) setState(() {});
    } catch (e, st) {
      debugPrint('❌ _loadUserData error: $e\n$st');
      profilePicture = Reused.defaultImage;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.sizeOf(context).height,
        screenWidth = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: Reused.backgroundColor(context),

      appBar: AppBar(
        backgroundColor: Reused.backgroundColor(context),

        leading: Padding(
          padding: EdgeInsets.only(left: 8), // Optional spacing from the edge
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: screenWidth * 0.5,
            ), // Give enough space for "Cancel"
            child: TextButton(
              onPressed: () {
                showUnsavedChangesDialog(context);
              },
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero, // Remove default padding
                minimumSize: Size(0, 0), // Let constraints handle the sizing
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                AppLocalizations.of(context)!.back,
                style: TextStyle(
                  fontSize: 16,
                  color: Reused.defaultColor(context),
                ),
                maxLines: 1,
              ),
            ),
          ),
        ),

        centerTitle: true,
        title: Text(
          AppLocalizations.of(context)!.editProfile,
          style: TextStyle(
            color: Reused.defaultColor(context),
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),

        actions: [
          TextButton(
            onPressed: () async {
              if (!await ensureSupabaseSession()) {
                print('⚠️ No Supabase session. User not signed in.');
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Could not connect to storage. Try again.'),
                    ),
                  );
                }
                return;
              }

              final isLocalImage = !profilePicture.startsWith('http');

              final confirmed = await saveChanges(
                context: context,
                uid: uid!,
                name: nameCtrl!.text,
                username: usernameCtrl!.text,
                website: websiteCtrl!.text,
                bio: bioCtrl!.text,
                email: emailCtrl!.text,
                phone: phoneCtrl!.text,
                gender: genderCtrl!.text,
                imagePath:
                    profilePicture.startsWith('http') ? null : profilePicture,
              );

              if (confirmed == true) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Changes saved'),
                      duration: Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
                print('✅ Confirmed and saved successfully');
              } else {
                print('❌ Changes discarded or dialog dismissed');
              }
            },
            child: Text(
              AppLocalizations.of(context)!.done,
              style: TextStyle(color: Reused.default_ColorII, fontSize: 15),
            ),
          ),
        ],
      ),

      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: screenWidth * .02),
        child: ListView(
          children: [
            SizedBox(height: screenHeight * .01),
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    backgroundImage:
                        profilePicture.startsWith('http')
                            ? NetworkImage(
                              '$profilePicture?v=${DateTime.now().millisecondsSinceEpoch}',
                            )
                            : File(profilePicture).existsSync()
                            ? FileImage(File(profilePicture)) as ImageProvider
                            : const AssetImage('assets/images/nwawy.JPG'),
                    radius: 60,
                  ),

                  TextButton(
                    onPressed: () async {
                      final path = await captureORselect(context, uid!);
                      if (path != null && mounted) {
                        setState(() {
                          profilePicture =
                              path; // ✅ Set local image path for preview
                        });
                      }
                    },
                    child: Text(
                      AppLocalizations.of(context)!.changeProfilePicture,
                      style: TextStyle(
                        color: Reused.default_ColorII,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: screenHeight * .001),

            Profile_Textfield(
              AppLocalizations.of(context)!.name,
              nameCtrl,
              nameHint,
              screenHeight,
              screenWidth,
              context,
            ),
            Profile_Textfield(
              AppLocalizations.of(context)!.username,
              usernameCtrl,
              usernameHint,
              screenHeight,
              screenWidth,
              context,
            ),
            Profile_Textfield(
              AppLocalizations.of(context)!.website,
              websiteCtrl,
              websiteHint,
              screenHeight,
              screenWidth,
              context,
            ),
            Profile_Textfield(
              AppLocalizations.of(context)!.bio,
              bioCtrl,
              bioHint,
              screenHeight,
              screenWidth,
              context,
            ),

            SizedBox(height: screenHeight * .03),

            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                TextButton(
                  onPressed: () {},
                  child: Text(
                    "Switch to Professional Account",
                    style: TextStyle(
                      color: Reused.default_ColorII,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: screenHeight * .05),

            Padding(
              padding: EdgeInsets.only(left: screenWidth * .035),
              child: Text(
                AppLocalizations.of(context)!.privateInformation,
                style: TextStyle(
                  color: Reused.defaultColor(context),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            SizedBox(height: screenHeight * .02),

            Profile_Textfield(
              AppLocalizations.of(context)!.email,
              emailCtrl,
              emailHint,
              screenHeight,
              screenWidth,
              context,
            ),
            Profile_Textfield(
              AppLocalizations.of(context)!.phone,
              phoneCtrl,
              phoneHint,
              screenHeight,
              screenWidth,
              context,
            ),
            Profile_Textfield(
              AppLocalizations.of(context)!.gender,
              genderCtrl,
              genderHint,
              screenHeight,
              screenWidth,
              context,
            ),
          ],
        ),
      ),
    );
  }
}
