import 'package:flutter/material.dart';

class Reused {
  // double screen_Height=MediaQuery.sizeOf(context).height,
  //    screen_Width=MediaQuery.sizeOf(context).width;

  static Color backgroundColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? Colors.black
          : Colors.white;

  static Color defaultColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black;
  static Color default_ColorII = Colors.blueAccent;

  static String defaultImage = "https://i.ibb.co/pBs9q9rr/nwawy.jpg";
  //https://ibb.co/99BNgGqd

  static ElevatedButton App_Button(
    BuildContext context,
    String labeltext,
    void Function()? onpress,
    double height,
    double width,
    double fontSize,
    Color backgroundColor,
    double radius,
  ) {
    return ElevatedButton(
      style: ButtonStyle(
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
        ),
        minimumSize: WidgetStateProperty.all(Size(width, height)),
        backgroundColor: WidgetStateProperty.all(backgroundColor),
      ),

      onPressed: onpress,

      child: Text(
        labeltext,
        style: TextStyle(
          color: Reused.defaultColor(context),
          fontSize: fontSize,
        ),
      ),
    );
  }

  static Widget Text_Field(
    String hintText,
    double radius,
    TextEditingController? controller,
  ) {
    return StatefulBuilder(
      builder: (context, setstate) {
        return TextField(
          controller: controller,

          decoration: InputDecoration(
            hintText: hintText,

            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: defaultColor(context), width: 2),
            ),
            hintStyle: TextStyle(
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.white70
                      : Colors.black45,
              fontWeight: FontWeight.normal,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(radius)),
            ),
          ),
        );
      },
    );
  }

  static Widget Password_Field(
    String hintText,
    double radius,
    TextEditingController? controller,
  ) {
    bool isPassword = hintText.toLowerCase().contains("password");
    bool obscureText = true;

    return StatefulBuilder(
      builder: (context, setState) {
        return TextField(
          controller: controller,
          obscureText: isPassword ? obscureText : false,
          decoration: InputDecoration(
            hintText: hintText,
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: defaultColor(context), width: 2),
            ),
            hintStyle: TextStyle(
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.white70
                      : Colors.black45,
              fontWeight: FontWeight.normal,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(radius)),
            ),
            suffixIcon:
                isPassword
                    ? IconButton(
                      icon: Icon(
                        obscureText ? Icons.visibility_off : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          obscureText = !obscureText;
                        });
                      },
                    )
                    : null,
          ),
        );
      },
    );
  }
}
