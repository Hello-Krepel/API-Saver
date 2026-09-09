import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:window_manager/window_manager.dart';
import 'package:tray_manager/tray_manager.dart';

class DesktopIntegrationService with TrayListener, WindowListener {
  final VoidCallback onQuickSwitcherTriggered;

  DesktopIntegrationService({required this.onQuickSwitcherTriggered});

  Future<void> initialize() async {
    // Only run on desktop platforms
    if (!kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
      // 1. Initialize Window Manager
      await windowManager.ensureInitialized();
      WindowOptions windowOptions = const WindowOptions(
        center: true,
        backgroundColor: Colors.transparent,
        skipTaskbar: false,
        titleBarStyle: TitleBarStyle.hidden,
      );
      await windowManager.waitUntilReadyToShow(windowOptions, () async {
        await windowManager.show();
        await windowManager.focus();
      });
      windowManager.addListener(this);
      
      // Override close behavior to hide instead of close
      await windowManager.setPreventClose(true);

      // 2. Initialize Hotkey Manager
      await hotKeyManager.unregisterAll();
      final hotKey = HotKey(
        key: PhysicalKeyboardKey.keyK,
        modifiers: [Platform.isMacOS ? HotKeyModifier.meta : HotKeyModifier.control, HotKeyModifier.shift],
        scope: HotKeyScope.system,
      );
      
      await hotKeyManager.register(
        hotKey,
        keyDownHandler: (hotKey) async {
          await showAppAndFocus();
          onQuickSwitcherTriggered();
        },
      );

      // 3. Initialize Tray Manager
      await trayManager.setIcon(
        Platform.isWindows ? 'assets/icon/app_icon.ico' : 'assets/icon/app_icon.png', // Ensure this exists or use default
      );
      Menu menu = Menu(
        items: [
          MenuItem(
            key: 'show_window',
            label: 'Show D\'s API Saver',
          ),
          MenuItem.separator(),
          MenuItem(
            key: 'exit_app',
            label: 'Exit',
          ),
        ],
      );
      await trayManager.setContextMenu(menu);
      trayManager.addListener(this);
    }
  }

  Future<void> showAppAndFocus() async {
    bool isVisible = await windowManager.isVisible();
    if (!isVisible) {
      await windowManager.show();
    }
    await windowManager.focus();
  }

  void dispose() {
    if (!kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
      windowManager.removeListener(this);
      trayManager.removeListener(this);
      hotKeyManager.unregisterAll();
    }
  }

  // --- WindowListener overrides ---
  @override
  void onWindowClose() async {
    // Hide to tray instead of closing
    bool isPreventClose = await windowManager.isPreventClose();
    if (isPreventClose) {
      await windowManager.hide();
    }
  }

  // --- TrayListener overrides ---
  @override
  void onTrayIconMouseDown() {
    showAppAndFocus();
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) async {
    if (menuItem.key == 'show_window') {
      await showAppAndFocus();
    } else if (menuItem.key == 'exit_app') {
      await windowManager.setPreventClose(false);
      await windowManager.close();
    }
  }
}
