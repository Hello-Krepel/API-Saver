import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:window_manager/window_manager.dart';
import 'package:tray_manager/tray_manager.dart';

class DesktopIntegrationService with TrayListener, WindowListener {
  final Future<void> Function() onQuickSwitcherTriggered;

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

      // 2. Initialize Hotkey Manager with multiple combinations
      await hotKeyManager.unregisterAll();
      
      final hotKeys = <HotKey>[
        // 1. Ctrl + Command / Win + K
        HotKey(
          key: PhysicalKeyboardKey.keyK,
          modifiers: [HotKeyModifier.control, HotKeyModifier.meta],
          scope: HotKeyScope.system,
        ),
        // 2. Ctrl + Shift + K (Windows/Linux) or Cmd + Shift + K (macOS)
        HotKey(
          key: PhysicalKeyboardKey.keyK,
          modifiers: [
            Platform.isMacOS ? HotKeyModifier.meta : HotKeyModifier.control,
            HotKeyModifier.shift,
          ],
          scope: HotKeyScope.system,
        ),
        // 3. Command/Win + Shift + K
        if (Platform.isWindows)
          HotKey(
            key: PhysicalKeyboardKey.keyK,
            modifiers: [HotKeyModifier.meta, HotKeyModifier.shift],
            scope: HotKeyScope.system,
          ),
        // 4. Ctrl + Alt + K (Ctrl + Option + K)
        HotKey(
          key: PhysicalKeyboardKey.keyK,
          modifiers: [HotKeyModifier.control, HotKeyModifier.alt],
          scope: HotKeyScope.system,
        ),
      ];

      for (final hk in hotKeys) {
        try {
          await hotKeyManager.register(
            hk,
            keyDownHandler: (hotKey) async {
              await onQuickSwitcherTriggered();
            },
          );
        } catch (e) {
          debugPrint('DesktopIntegrationService: Failed to register hotkey $hk: $e');
        }
      }

      // 3. Initialize Tray Manager with disk-backed icon
      final trayIconPath = await _resolveTrayIconPath();
      try {
        await trayManager.setIcon(trayIconPath);
        await trayManager.setToolTip("D's API Saver");
      } catch (e) {
        debugPrint('DesktopIntegrationService: Failed to set tray icon: $e');
      }

      final menu = Menu(
        items: [
          MenuItem(
            key: 'show_window',
            label: "Show D's API Saver",
          ),
          MenuItem(
            key: 'quick_search',
            label: "Quick Search (${Platform.isMacOS ? '⌘⇧K / ⌃⌘K' : 'Ctrl+Win+K / Ctrl+Shift+K'})",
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

  /// Extracts the tray icon to disk so Win32 LoadImage and other OS loaders can read it
  static Future<String> _resolveTrayIconPath() async {
    final iconName = Platform.isWindows ? 'app_icon.ico' : 'app_icon.png';
    final assetPath = 'assets/icon/$iconName';
    try {
      final byteData = await rootBundle.load(assetPath);
      final tempDir = await getTemporaryDirectory();
      final iconFile = File('${tempDir.path}${Platform.pathSeparator}$iconName');
      await iconFile.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
      if (await iconFile.exists()) {
        return iconFile.path;
      }
    } catch (e) {
      debugPrint('DesktopIntegrationService: Error extracting tray icon asset: $e');
    }
    return assetPath;
  }

  Future<void> showAppAndFocus() async {
    await windowManager.show();
    await windowManager.setSkipTaskbar(false);
    if (await windowManager.isMinimized()) {
      await windowManager.restore();
    }
    await windowManager.focus();
  }

  Future<void> hideApp() async {
    await windowManager.hide();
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
      await hideApp();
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
    } else if (menuItem.key == 'quick_search') {
      await onQuickSwitcherTriggered();
    } else if (menuItem.key == 'exit_app') {
      await windowManager.setPreventClose(false);
      await windowManager.close();
    }
  }
}

