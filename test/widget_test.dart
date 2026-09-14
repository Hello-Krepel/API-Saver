// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:api_key_manager/providers/vault_provider.dart';
import 'package:api_key_manager/providers/settings_provider.dart';
import 'package:api_key_manager/ui/screens/auth_screen.dart';

class TestVaultProvider extends VaultProvider {
  @override
  bool get isInitialized => true;

  @override
  bool get hasVault => false;

  @override
  bool get isUnlocked => false;

  @override
  String get activeVaultId => 'default';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App launch smoke test displays master password setup', (WidgetTester tester) async {
    final vaultProvider = TestVaultProvider();
    final settingsProvider = SettingsProvider();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<VaultProvider>.value(value: vaultProvider),
          ChangeNotifierProvider<SettingsProvider>.value(value: settingsProvider),
        ],
        child: const MaterialApp(
          home: AuthScreen(),
        ),
      ),
    );

    await tester.pump();

    expect(find.textContaining('Setup Master Password'), findsOneWidget);
  });
}
