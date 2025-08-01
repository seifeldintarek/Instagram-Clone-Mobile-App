import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  bool isDarkMode = false;

  ThemeProvider() {
    _loadTheme();
  }

  void toggleTheme() {
    isDarkMode = !isDarkMode;
    _saveTheme(isDarkMode);
    notifyListeners();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    isDarkMode = prefs.getBool('isDarkMode') ?? false;
    notifyListeners();
  }

  Future<void> _saveTheme(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', value);
  }

  void setTheme(bool value) {
    isDarkMode = value;
    _saveTheme(value);
    notifyListeners();
  }
}

// Language provider to toggle between English and French
class LanguageProvider extends ChangeNotifier {
  Locale locale = Locale('en');

  void toggleLanguage() {
    locale = locale.languageCode == 'en' ? Locale('fr') : Locale('en');
    notifyListeners();
  }
}
