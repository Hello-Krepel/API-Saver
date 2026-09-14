import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

class DesktopTitleBar extends StatefulWidget implements PreferredSizeWidget {
  final Widget? leading;
  final String title;

  const DesktopTitleBar({
    super.key,
    this.leading,
    this.title = "D's API Saver",
  });

  @override
  Size get preferredSize => const Size.fromHeight(38);

  static bool get isDesktop =>
      !kIsWeb &&
      !Platform.environment.containsKey('FLUTTER_TEST') &&
      (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  @override
  State<DesktopTitleBar> createState() => _DesktopTitleBarState();
}

class _DesktopTitleBarState extends State<DesktopTitleBar> with WindowListener {
  bool _isMaximized = false;

  @override
  void initState() {
    super.initState();
    if (DesktopTitleBar.isDesktop) {
      try {
        windowManager.addListener(this);
        _checkMaximized();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    if (DesktopTitleBar.isDesktop) {
      try {
        windowManager.removeListener(this);
      } catch (_) {}
    }
    super.dispose();
  }

  Future<void> _checkMaximized() async {
    try {
      final maximized = await windowManager.isMaximized();
      if (mounted) {
        setState(() => _isMaximized = maximized);
      }
    } catch (_) {}
  }

  @override
  void onWindowMaximize() {
    if (mounted) setState(() => _isMaximized = true);
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) setState(() => _isMaximized = false);
  }

  void _handleMinimize() async {
    try {
      await windowManager.minimize();
    } catch (_) {}
  }

  void _handleMaximizeRestore() async {
    try {
      if (_isMaximized) {
        await windowManager.unmaximize();
      } else {
        await windowManager.maximize();
      }
    } catch (_) {}
  }

  void _handleClose() async {
    try {
      await windowManager.close();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (!DesktopTitleBar.isDesktop) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 38,
      decoration: const BoxDecoration(
        color: Color(0xFF16161E),
        border: Border(
          bottom: BorderSide(color: Colors.white10, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Drag area wrapping title and brand
          Expanded(
            child: DragToMoveArea(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onDoubleTap: _handleMaximizeRestore,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      widget.leading ??
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.deepPurpleAccent.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              Icons.vpn_key_rounded,
                              size: 14,
                              color: Colors.tealAccent,
                            ),
                          ),
                      const SizedBox(width: 8),
                      Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'AES-256',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Colors.tealAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Window action buttons
          _WindowActionButton(
            icon: Icons.minimize,
            tooltip: 'Minimize',
            onTap: _handleMinimize,
          ),
          _WindowActionButton(
            icon: _isMaximized ? Icons.filter_none_rounded : Icons.crop_square_rounded,
            iconSize: _isMaximized ? 12 : 14,
            tooltip: _isMaximized ? 'Restore' : 'Maximize',
            onTap: _handleMaximizeRestore,
          ),
          _WindowActionButton(
            icon: Icons.close_rounded,
            isClose: true,
            tooltip: 'Close (Hide to Tray)',
            onTap: _handleClose,
          ),
        ],
      ),
    );
  }
}

class _WindowActionButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isClose;
  final String tooltip;
  final double iconSize;

  const _WindowActionButton({
    required this.icon,
    required this.onTap,
    this.isClose = false,
    required this.tooltip,
    this.iconSize = 14,
  });

  @override
  State<_WindowActionButton> createState() => _WindowActionButtonState();
}

class _WindowActionButtonState extends State<_WindowActionButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final hoverColor = widget.isClose
        ? Colors.redAccent.shade700
        : Colors.white.withValues(alpha: 0.1);

    final button = GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 44,
        height: 38,
        color: _isHovered ? hoverColor : Colors.transparent,
        alignment: Alignment.center,
        child: Icon(
          widget.icon,
          size: widget.iconSize,
          color: _isHovered && widget.isClose ? Colors.white : Colors.white70,
        ),
      ),
    );

    final hasOverlay = Overlay.maybeOf(context) != null;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: hasOverlay
          ? Tooltip(
              message: widget.tooltip,
              waitDuration: const Duration(milliseconds: 600),
              child: button,
            )
          : button,
    );
  }
}
