import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/legacy.dart' as legacy;
import 'package:window_manager/window_manager.dart';

/// Thin wrapper around native window / wakelock / immersive APIs.
///
/// Everything here is best-effort: platforms without the plugin (or widget
/// tests) must not prevent the clock itself from running.
class PlatformBridge {
  bool get isDesktop =>
      Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  bool get isAndroid => Platform.isAndroid;

  Future<void> configureDesktopWindow() async {
    if (!isDesktop) return;
    try {
      final window = WindowManager.instance.getCurrent();
      if (window == null) return;
      window.title = 'OpenTime';
      window.isFullScreenable = true;
      window.minimumSize = const Size(430, 700).toNative();
      window.setSize(const Size(1120, 760).toNative(), false);
      window.center();
      window.show();
    } on Object {
      // The clock is still usable without native window decorations.
    }
  }

  /// Switches the Windows window (or Android system bars) into clock mode.
  Future<void> setFullscreen(bool enabled) async {
    if (isDesktop) {
      try {
        final window = WindowManager.instance.getCurrent();
        window?.isFullScreen = enabled;
      } on Object {
        // Ignore: tests / unsupported desktop sessions.
      }
      return;
    }
    if (isAndroid) {
      try {
        await SystemChrome.setEnabledSystemUIMode(
          enabled ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
        );
      } on Object {
        // Ignore platform channel failures.
      }
    }
  }

  Future<void> setKeepAwake(bool enabled) async {
    try {
      if (enabled) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } on Object {
      // Desktop environments may refuse the request; it is advisory only.
    }
  }

  /// Keeps the Windows title bar in step with the in-app theme. On Android the
  /// system handles the status/navigation bars. Failures are harmless.
  Future<void> setWindowAppearance({required bool dark}) async {
    if (!isDesktop) return;
    try {
      // window_manager still exposes title-bar brightness through its legacy
      // facade; its replacement API has no equivalent yet.
      // ignore: deprecated_member_use
      await legacy.windowManager.setBrightness(
        dark ? Brightness.dark : Brightness.light,
      );
    } on Object {
      // An unsupported desktop session keeps the default title bar.
    }
  }
}
