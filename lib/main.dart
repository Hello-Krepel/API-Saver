import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'providers/vault_provider.dart';
import 'providers/settings_provider.dart';
import 'core/subscription_service.dart';
import 'ui/screens/auth_screen.dart';
import 'ui/screens/dashboard_screen.dart';

import 'core/desktop_integration.dart';
import 'core/companion_bridge_service.dart';
import 'core/widget_service.dart';
import 'ui/widgets/quick_switcher_dialog.dart';
import 'ui/widgets/desktop_title_bar.dart';
import 'ui/screens/splash_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
DesktopIntegrationService? desktopService;
final CompanionBridgeService companionBridge = CompanionBridgeService();

bool _isQuickSwitcherOpen = false;

Future<void> _handleQuickSwitcherTriggered() async {
  if (_isQuickSwitcherOpen) {
    if (navigatorKey.currentState?.canPop() ?? false) {
      navigatorKey.currentState?.pop();
    }
    _isQuickSwitcherOpen = false;
    return;
  }

  await desktopService?.showAppAndFocus();

  final context = navigatorKey.currentContext;
  if (context != null && context.mounted) {
    _isQuickSwitcherOpen = true;
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      builder: (context) => QuickSwitcherDialog(
        onDismissed: () {
          _isQuickSwitcherOpen = false;
        },
      ),
    ).then((_) {
      _isQuickSwitcherOpen = false;
    });
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  desktopService = DesktopIntegrationService(
    onQuickSwitcherTriggered: _handleQuickSwitcherTriggered,
  );
  await desktopService?.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => VaultProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(
          create: (_) => SubscriptionService()..initialize(),
        ),
      ],
      child: const ApiKeyManagerApp(),
    ),
  );
}

class ApiKeyManagerApp extends StatelessWidget {
  const ApiKeyManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "D's API Saver",
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.deepPurple,
        colorScheme: const ColorScheme.dark(
          primary: Colors.deepPurpleAccent,
          secondary: Colors.tealAccent,
        ),
        scaffoldBackgroundColor: const Color(0xFF121212),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1F1F1F),
          elevation: 0,
        ),
        cardColor: const Color(0xFF1E1E1E),
      ),
      builder: (context, child) {
        final content = child ?? const SizedBox.shrink();
        if (!DesktopTitleBar.isDesktop) {
          return content;
        }
        return Material(
          color: const Color(0xFF121212),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DesktopTitleBar(),
              Expanded(child: content),
            ],
          ),
        );
      },
      home: const SplashScreen(),
    );
  }
}

class AutoLockWrapper extends StatefulWidget {
  final Widget child;
  const AutoLockWrapper({super.key, required this.child});

  @override
  State<AutoLockWrapper> createState() => _AutoLockWrapperState();
}

class _AutoLockWrapperState extends State<AutoLockWrapper> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    if (!mounted) return;
    final settings = context.read<SettingsProvider>();
    final minutes = settings.autoLockMinutes;
    if (minutes > 0) {
      _timer = Timer(Duration(minutes: minutes), _lockVault);
    }
  }

  void _lockVault() {
    if (!mounted) return;
    final vaultProvider = context.read<VaultProvider>();
    if (vaultProvider.isUnlocked) {
      vaultProvider.lockVault();
    }
  }

  void _handleUserInteraction([_]) {
    _startTimer();
  }

  @override
  Widget build(BuildContext context) {
    // Listen to settings changes to update timer if duration changes
    context.select<SettingsProvider, int>((s) => s.autoLockMinutes);
    _startTimer(); // Restart timer if settings change

    return Listener(
      onPointerDown: _handleUserInteraction,
      onPointerMove: _handleUserInteraction,
      onPointerUp: _handleUserInteraction,
      behavior: HitTestBehavior.translucent,
      child: widget.child,
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  void initState() {
    super.initState();
    // Run bridge configuration after first frame when providers are ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncBridge();
      final vault = context.read<VaultProvider>();
      WidgetService().initialize(context, vault);
    });
  }

  void _syncBridge() {
    if (!mounted) return;
    final vault = context.read<VaultProvider>();
    final settings = context.read<SettingsProvider>();
    _configureBridge(vault, settings);
  }

  void _configureBridge(VaultProvider vault, SettingsProvider settings) {
    if (!kIsWeb) {
      companionBridge.configure(
        pairingToken: settings.companionPairingToken,
        pairingPin: settings.companionPairingPin,
        keysFetcher: () => vault.vault?.keys,
        keyUpdater: (key) => vault.updateKey(key),
        keyAdder: (key) => vault.addKey(key),
        subscriptionUpdater: (active) => context
            .read<SubscriptionService>()
            .setPairedAndroidEntitlement(active),
      );
      companionBridge.setVaultUnlocked(vault.isUnlocked);
      if (settings.isCompanionBridgeEnabled && vault.isUnlocked) {
        companionBridge.start();
      } else {
        companionBridge.stop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<VaultProvider, SettingsProvider>(
      builder: (context, vaultProvider, settings, child) {
        // React to any vault or settings change
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _configureBridge(vaultProvider, settings);
          if (vaultProvider.isUnlocked) {
            WidgetService().checkPendingCopy(context, vaultProvider);
          }
        });

        if (!vaultProvider.isInitialized) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (vaultProvider.isUnlocked) {
          return const DashboardScreen();
        } else {
          return const AuthScreen();
        }
      },
    );
  }
}
