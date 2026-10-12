# API Key Manager

Secure Local Desktop & Mobile Application for Managing AI Model API Keys.

## Implementation Status

Based on the original Concept Document, here is the current progress of the application:

### ✅ Completed
- **Core Security:** Master password with Argon2id derivation and AES-256-GCM encryption.
- **Data Model:** Hierarchical structure for Vault and API Keys (supporting id, name, service, environment, notes, tags, colors, expiration dates).
- **Biometric Unlock:** Device-level biometric authentication implemented using `local_auth`.
- **Auto-lock:** Configurable inactivity-based auto-lock integrated with app-wide user interaction listeners.
- **Clipboard Operations:** One-click copy-to-clipboard with an optional background timer to clear the clipboard after 30 seconds.
- **Folders, Tags, Color Coding UI:** Full UI implemented for creating folders with colors, assigning keys, adding custom tags, and filtering the dashboard through a responsive sidebar/drawer.
- **Encrypted Export / Import:** Self-contained encrypted backup bundles for cross-device migration.
- **API Key Management:** UI for adding, editing, and deleting keys.
- **Search & Expiration:** Dashboard with text search, expiration detection, and proactive alert modals for expired/expiring keys.
- **Masked Keys by Default:** Keys are hidden behind a toggle/reveal mechanism to prevent shoulder surfing.
- **Cross-Platform Foundation:** Single Flutter codebase targeting Android, iOS, Windows, macOS, and Linux.
- **Share-Sheet Integration:** Supports receiving text (API keys) via native Android share-sheet and instantly opens the "Add Key" dialog.
- **Quick-add from Clipboard:** Automatically parses clipboard contents on app resume for recognized API key formats and prompts to save.
- **Dead-man Switch:** Optional security feature to permanently wipe the vault if not unlocked for a configurable period (30, 60, 90, 180, or 365 days).
- **"Test Key" Action:** Native live testing of keys against 9 provider endpoints (OpenAI, Anthropic Claude, Google Gemini, Groq, Hugging Face, Mistral AI, Cohere, OpenRouter, GitHub) with visual status badges and timeout protection.
- **Usage Logs:** Tracks and displays an action history for each key (copied, tested, edited) directly in the key details view.
- **Multiple Vaults:** Support for separate work and personal vaults with different master passwords.
- **Quick Switcher:** Global Spotlight/Raycast-style overlay to retrieve keys via `Ctrl/Cmd + Shift + K`.
- **System Tray Integration:** App runs persistently in the background (desktop).
- **Drag-and-Drop .env Import:** Drag `.env` files into the app to intelligently parse and bulk-import API keys (desktop).
- **Android ↔ Windows Bridge:** Pair the Android app with the Windows vault over a local network to browse and copy keys.

To connect, unlock the Windows vault, enable **Android ↔ Windows Bridge** in Settings, then enter the Windows PC's local IP address and the displayed PIN in the Android app's bridge dialog. Keep both devices on the same trusted private Wi-Fi; the local connection uses HTTP. On Windows, run `ipconfig` to find the IPv4 address. For USB, run `adb reverse tcp:41233 tcp:41233` and use `127.0.0.1` as the address.

- **Home-screen Widget:** Android home-screen widget displaying favorite API keys with masked previews, one-tap quick copying, auto-lock security masking, and direct app unlock integration.

### 🚀 To Be Started
**Desktop-Specific:**
- (All planned desktop features are implemented!)

**Mobile-Specific:**
- (All planned mobile features are implemented!)

**Advanced Features:**
- (All planned advanced features are implemented!)

