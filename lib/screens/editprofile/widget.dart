import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:instaclone/l10n/app_localizations.dart';

Widget Profile_Textfield(
  String label,
  TextEditingController? controller,
  String hintText,
  double height,
  double width,
  BuildContext context,
) {
  return SizedBox(
    height: height * .052,
    child: ListTile(
      leading: Text(
        label,
        style: TextStyle(
          color: Reused.defaultColor(context),
          fontSize: 16,
          // fontWeight: FontWeight.bold
        ),
      ),

      title:
          label == "Gender"
              ? PopGender(context, controller)
              : Padding(
                padding: EdgeInsets.only(left: width * .05),
                child: TextField(
                  controller: controller,

                  decoration: InputDecoration(
                    fillColor: Reused.backgroundColor(context),
                    hintText: hintText,
                    hintStyle: TextStyle(color: Colors.black45, fontSize: 14),

                    border: InputBorder.none,
                  ),
                ),
              ),
    ),
  );
}

Widget PopGender(BuildContext context, TextEditingController? controller) {
  String? selectedGender; // Nullable, starts as null

  return StatefulBuilder(
    builder: (BuildContext context, StateSetter setState) {
      double screenHeight = MediaQuery.sizeOf(context).height,
          screenWidth = MediaQuery.sizeOf(context).width;
      return Container(
        height: screenHeight * .05,
        margin: EdgeInsets.symmetric(horizontal: screenWidth * .02),
        decoration: BoxDecoration(border: Border.all(style: BorderStyle.none)),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: selectedGender,
            hint: Text(
              "Select gender",
              style: TextStyle(color: Colors.black45, fontSize: 14),
            ), // shown when value is null
            items: [
              DropdownMenuItem(
                value: 'M',
                child: Text(
                  'M',
                  style: TextStyle(
                    color: Reused.defaultColor(context),
                    fontSize: 15,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ),
              DropdownMenuItem(
                value: 'F',
                child: Text(
                  'F',
                  style: TextStyle(
                    color: Reused.defaultColor(context),
                    fontSize: 15,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ),
              DropdownMenuItem(
                value: 'Hamada',
                child: Text(
                  'Hamada (Other)',
                  style: TextStyle(
                    color: Reused.defaultColor(context),
                    fontSize: 15,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ),
            ],
            onChanged: (String? newValue) {
              if (newValue != null) {
                setState(() {
                  selectedGender = newValue;
                  controller?.text = newValue;
                });
              }
            },
          ),
        ),
      );
    },
  );
}

void showUnsavedChangesDialog(BuildContext context) {
  showDialog(
    context: context,
    barrierDismissible: false, // prevent dismissing by tapping outside
    builder: (BuildContext context) {
      return AlertDialog(
        title: Center(
          child: const Text(
            'Changes are unsaved',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ),
        content: Text(
          'Do you want to discard changes and go back?',
          style: TextStyle(
            color: Reused.defaultColor(context),
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
              // Navigator.of(context).pop(); // Close dialog
              // Navigator.of(context).pop(); // Go back
            },
            child: Text(
              AppLocalizations.of(context)!.back,
              style: TextStyle(color: Colors.red, fontSize: 14),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Just close the dialog
            },
            child: const Text(
              'Discard',
              style: TextStyle(fontSize: 14, color: Colors.black),
            ),
          ),
        ],
      );
    },
  );
}

Future<bool?> saveChanges({
  required BuildContext context,
  required String uid,
  required String name,
  required String username,
  String? website,
  String? bio,
  required String email,
  String? phone,
  String? gender,
  String? imagePath,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext context) {
      bool isLoading = false;

      return StatefulBuilder(
        builder: (ctx, setDlgState) {
          void show(String msg) {
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(msg)));
            }
          }

          return AlertDialog(
            title: const Center(
              child: Text(
                'Confirm Changes?',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
            actionsAlignment: MainAxisAlignment.center,
            content:
                isLoading
                    ? const SizedBox(
                      height: 40,
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.green,
                        ),
                      ),
                    )
                    : null,
            actions: [
              TextButton(
                onPressed:
                    isLoading
                        ? null
                        : () async {
                          setDlgState(() => isLoading = true);

                          if (uid.isEmpty) {
                            show('Invalid user ID.');
                            setDlgState(() => isLoading = false);
                            return;
                          }

                          Map<String, dynamic> current = {};
                          try {
                            final docSnap =
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(uid)
                                    .get();
                            if (!docSnap.exists) {
                              show('User document does not exist.');
                              setDlgState(() => isLoading = false);
                              return;
                            }
                            current = docSnap.data() ?? {};
                          } catch (e) {
                            show('Failed to load user data: $e');
                            setDlgState(() => isLoading = false);
                            return;
                          }

                          final newUsername = username.trim();
                          final newEmail = email.trim().toLowerCase();

                          try {
                            if (newUsername !=
                                (current['Username'] as String? ?? '')) {
                              final dup =
                                  await FirebaseFirestore.instance
                                      .collection('users')
                                      .where('Username', isEqualTo: newUsername)
                                      .limit(10)
                                      .get();
                              final dupOther = dup.docs.where(
                                (d) => d.id != uid,
                              );
                              if (dupOther.isNotEmpty) {
                                show('Username already in use.');
                                setDlgState(() => isLoading = false);
                                return;
                              }
                            }

                            if (newEmail !=
                                (current['Email'] as String? ?? '')
                                    .toLowerCase()) {
                              final dup =
                                  await FirebaseFirestore.instance
                                      .collection('users')
                                      .where('Email', isEqualTo: newEmail)
                                      .limit(10)
                                      .get();
                              final dupOther = dup.docs.where(
                                (d) => d.id != uid,
                              );
                              if (dupOther.isNotEmpty) {
                                show('E-mail already registered.');
                                setDlgState(() => isLoading = false);
                                return;
                              }
                            }
                          } catch (e) {
                            show('Failed to check duplicates: $e');
                            setDlgState(() => isLoading = false);
                            return;
                          }

                          String? uploadedImageUrl;
                          if (imagePath != null &&
                              !imagePath.startsWith('http')) {
                            try {
                              uploadedImageUrl = await uploadOrUpdatePhoto(
                                context,
                                imagePath,
                                uid,
                              );
                            } catch (e) {
                              show('Failed to upload image');
                              setDlgState(() => isLoading = false);
                              return;
                            }
                          }

                          final authUser = FirebaseAuth.instance.currentUser;
                          if (authUser == null) {
                            show('No signed-in user.');
                            setDlgState(() => isLoading = false);
                            return;
                          }
                          if (newEmail != authUser.email) {
                            try {
                              await authUser.verifyBeforeUpdateEmail(newEmail);
                            } on FirebaseAuthException catch (e) {
                              if (e.code == 'requires-recent-login') {
                                show(
                                  'Please re-authenticate to change your e-mail.',
                                );
                              } else {
                                show('Failed to update Auth email');
                              }
                              setDlgState(() => isLoading = false);
                              return;
                            } catch (e) {
                              show('Failed to update Auth email: $e');
                              setDlgState(() => isLoading = false);
                              return;
                            }
                          }

                          final update = <String, dynamic>{
                            'Name': name.trim(),
                            'name_lower': name.trim().toLowerCase(),
                            'username_lower': newUsername.toLowerCase(),
                            'Username': newUsername,
                            'Website': (website ?? '').trim(),
                            'Bio': (bio ?? '').trim(),
                            'Email': newEmail,
                            'Phone': phone?.trim(),
                            'Gender': gender?.trim(),
                            'UpdatedAt': FieldValue.serverTimestamp(),
                            if (uploadedImageUrl != null)
                              'ProfilePicture': uploadedImageUrl,
                          }..removeWhere(
                            (k, v) => v == null || (v is String && v.isEmpty),
                          );

                          try {
                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(uid)
                                .update(update);
                          } catch (e) {
                            show('Failed to update profile: $e');
                            setDlgState(() => isLoading = false);
                            return;
                          }

                          if (context.mounted) Navigator.of(context).pop(true);
                        },
                child: Text(
                  AppLocalizations.of(context)!.confirm,
                  style: TextStyle(color: Colors.red),
                ),
              ),
              TextButton(
                onPressed:
                    isLoading ? null : () => Navigator.of(context).pop(false),
                child: const Text(
                  'Discard',
                  style: TextStyle(color: Colors.black),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

Future<String?> captureORselect(BuildContext context, String uid) async {
  return showDialog<String>(
    context: context,
    builder: (BuildContext ctx) {
      return AlertDialog(
        title: const Text("Choose Image Source"),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          TextButton(
            onPressed: () async {
              final path = await captureImageFromCamera();
              if (ctx.mounted) {
                Navigator.of(
                  ctx,
                ).pop(path); // only pops after capture completes
              }
            },
            child: const Text("Capture"),
          ),
          TextButton(
            onPressed: () async {
              final path = await selectImageFromGallery();
              if (ctx.mounted) {
                Navigator.of(
                  ctx,
                ).pop(path); // only pops after gallery selection
              }
            },
            child: const Text("Select"),
          ),
        ],
      );
    },
  );
}

Future<String?> selectImageFromGallery() async {
  if (await Permission.photos.request().isDenied) {
    // The user denied permission
    openAppSettings(); // optional: open app settings
  }
  final picker = ImagePicker();
  final XFile? picked = await picker.pickImage(source: ImageSource.gallery);

  return picked?.path; // returns null if user cancels
}

Future<String?> captureImageFromCamera() async {
  final picker = ImagePicker();
  final XFile? captured = await picker.pickImage(source: ImageSource.camera);

  return captured?.path; // returns null if cancelled
}

Future<String?> uploadOrUpdatePhoto(
  BuildContext context,
  String imagePath,
  String uid,
) async {
  final supabase = Supabase.instance.client;
  final storage = supabase.storage.from(
    'pp',
  ); // 'pp' is your Supabase bucket name

  // 1️⃣ Compress image
  final imageBytes = await FlutterImageCompress.compressWithFile(
    imagePath,
    quality: 70,
    minWidth: 600,
    minHeight: 600,
  );

  if (imageBytes == null) return null;

  // 2️⃣ Upload to Supabase (overwrites if exists)
  final fileName = '$uid.jpg';

  await storage.uploadBinary(
    fileName,
    imageBytes,
    fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
  );

  return storage.getPublicUrl(fileName);
}
