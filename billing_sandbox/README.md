# Local subscription sandbox

This server is a development aid only. It stores temporary entitlements in
memory, does not contact Google Play or a payment processor, and must not be
deployed or exposed to the public internet. A restart clears its data.

## Start the sandbox backend

From the repository root, in PowerShell:

```powershell
dart run -DPAYMENTS_SANDBOX=true billing_sandbox/server.dart
```

It listens on `127.0.0.1:8787` by default. For a physical Android device on
the same trusted Wi-Fi, bind to the PC's LAN interface and allow the port in
Windows Firewall only for the private network:

```powershell
$env:BILLING_SANDBOX_BIND = '0.0.0.0'
dart run -DPAYMENTS_SANDBOX=true billing_sandbox/server.dart
```

Do not forward this port from your router or expose it to the public internet.

## Run the Windows app

In a second terminal:

```powershell
flutter run -d windows --dart-define=SUBSCRIPTION_API_BASE_URL=http://127.0.0.1:8787
```

Use a sandbox account ID such as `test-user-1` and the same ID in both apps.
Choose **Run Windows sandbox checkout** and then approve or decline the
simulated result. This is not a real checkout.

## Test Android Google Play Billing

1. Create a subscription product with ID `api_saver_quarterly` in Play Console.
   The app can use another ID if both the app's
   `PLAY_SUBSCRIPTION_PRODUCT_ID` define and this server are updated to match.
2. Configure a three-month auto-renewing base plan and the intended 30-day
   introductory free trial in Play Console.
3. Add your Google account as a license tester, then install the configured
   build on a device with Google Play.
4. For an Android emulator, connect to the PC backend with:

   ```powershell
   flutter run -d <android-device> `
     --dart-define=SUBSCRIPTION_API_BASE_URL=http://10.0.2.2:8787
   ```

   For a physical device, use the PC's private LAN IP instead of `10.0.2.2`.
5. Use a test payment method offered by Google Play. The sandbox server accepts
   a non-empty test purchase token to exercise the app flow; it does **not**
   verify that token with Google.

Google Play test purchases do not charge the tester. Follow Google's current
license tester and test-track instructions before attempting a purchase.

## What this sandbox does not do

- It does not verify Google purchase tokens or receive store lifecycle events.
- It does not authenticate users; the account ID is only a test label.
- It does not connect a real Windows payment gateway.
- Its in-memory entitlement data is not durable or shared between computers.
- It must never control production access or handle live payment credentials.

Production needs authenticated user accounts, durable storage, Google Play
Developer API verification and notifications, plus a selected Windows payment
provider and its verified server-side webhook flow. Keep vault data and
encryption keys out of that service.
