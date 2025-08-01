import 'package:flutter/material.dart';

class LifecycleManager extends WidgetsBindingObserver {
  static final LifecycleManager _instance = LifecycleManager._internal();

  factory LifecycleManager() => _instance;

  LifecycleManager._internal();

  void init() {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('🌍 AppLifecycleState changed to $state');

    if (state == AppLifecycleState.paused) {
      // App went to background
    } else if (state == AppLifecycleState.resumed) {
      // App came to foreground
      // 🔄 Optionally: reload auth, refresh tokens, resume tasks
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
  }
}
