import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:api_key_manager/providers/vault_provider.dart';
import 'package:api_key_manager/providers/settings_provider.dart';
import 'package:api_key_manager/ui/screens/auth_screen.dart';
import 'package:api_key_manager/ui/widgets/add_key_dialog.dart';
import 'package:api_key_manager/models/vault.dart';
import 'package:api_key_manager/models/api_key.dart';

class TestVaultProvider extends VaultProvider {
  final bool _hasVaultValue;
  final bool _isUnlockedValue;
  final Vault? _mockVault;

  TestVaultProvider({
    bool hasVault = false,
    bool isUnlocked = false,
    Vault? vault,
  })  : _hasVaultValue = hasVault,
        _isUnlockedValue = isUnlocked,
        _mockVault = vault;

  @override
  bool get isInitialized => true;

  @override
  bool get hasVault => _hasVaultValue;

  @override
  bool get isUnlocked => _isUnlockedValue;

  @override
  Vault? get vault => _mockVault ?? Vault();

  @override
  String get activeVaultId => 'default';

  @override
  Future<void> addKey(ApiKey key) async {
    _mockVault?.keys.add(key);
  }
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

  testWidgets('AuthScreen master password field has working eye icon toggle', (WidgetTester tester) async {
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

    // Verify Master Password field exists and is initially obscured
    final textFieldFinder = find.widgetWithText(TextField, 'Master Password');
    expect(textFieldFinder, findsOneWidget);
    TextField textField = tester.widget<TextField>(textFieldFinder);
    expect(textField.obscureText, isTrue);

    // Verify eye icon (Icons.visibility) is present
    final eyeButtonFinder = find.byIcon(Icons.visibility);
    expect(eyeButtonFinder, findsOneWidget);

    // Tap eye icon to reveal password
    await tester.tap(eyeButtonFinder);
    await tester.pump();

    // Verify text is now revealed and icon switched to Icons.visibility_off
    textField = tester.widget<TextField>(textFieldFinder);
    expect(textField.obscureText, isFalse);
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);

    // Tap again to hide
    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pump();

    textField = tester.widget<TextField>(textFieldFinder);
    expect(textField.obscureText, isTrue);
    expect(find.byIcon(Icons.visibility), findsOneWidget);
  });

  testWidgets('AddKeyDialog displays fields in correct order and enforces mandatory expiry with No Expiry option', (WidgetTester tester) async {
    final mockVault = Vault();
    final vaultProvider = TestVaultProvider(hasVault: true, isUnlocked: true, vault: mockVault);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<VaultProvider>.value(value: vaultProvider),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: AddKeyDialog(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // 1. Verify field order: Key Name, API Key Value, Service / Provider
    final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(textFields.length, greaterThanOrEqualTo(3));
    expect(textFields[0].decoration?.labelText, equals('Key Name'));
    expect(textFields[1].decoration?.labelText, equals('API Key Value'));
    expect(textFields[2].decoration?.labelText, equals('Service / Provider'));

    // 2. Verify Key Expiration header and No Expiry option
    expect(find.text('Key Expiration *'), findsOneWidget);
    expect(find.text('REQUIRED'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'No Expiry'), findsOneWidget);

    // 3. Enter Name, Key Value, and Service (ordered 0, 1, 2)
    final formFieldFinders = find.byType(TextFormField);
    await tester.enterText(formFieldFinders.at(0), 'Test OpenAI');
    await tester.enterText(formFieldFinders.at(1), 'sk-test12345678901234567890');
    await tester.enterText(formFieldFinders.at(2), 'OpenAI');

    // 4. Try saving without choosing an expiration -> should show validation error
    await tester.ensureVisible(find.text('Save Key'));
    await tester.tap(find.text('Save Key'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Please select an expiration date or choose "No Expiry"'), findsOneWidget);

    // 5. Select "No Expiry"
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'No Expiry'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'No Expiry'));
    await tester.pumpAndSettle();

    expect(find.text('No Expiry — Key will never expire'), findsOneWidget);

    // 6. Save now -> should save successfully
    await tester.ensureVisible(find.text('Save Key'));
    await tester.tap(find.text('Save Key'));
    await tester.pumpAndSettle();

    expect(mockVault.keys.length, equals(1));
    expect(mockVault.keys.first.name, equals('Test OpenAI'));
    expect(mockVault.keys.first.keyValue, equals('sk-test12345678901234567890'));
    expect(mockVault.keys.first.service, equals('OpenAI'));
    expect(mockVault.keys.first.expires, isNull);
  });
}
