# D's API Saver Companion Browser Extension (Manifest V3)

A companion browser extension for Google Chrome, Microsoft Edge, Brave, and other Chromium-based browsers that integrates with your local **D's API Saver** desktop application.

---

## 🚀 Features

- **Direct Local Connection**: Communicates strictly via loopback (`http://127.0.0.1:41233`) with Bearer token authentication. Your keys never touch third-party servers.
- **Real-Time Status**: Displays live vault states (**Unlocked**, **Locked**, **Disconnected**).
- **Search & Filter**: Rapidly filter API keys by name, service, or environment (`PROD`, `STAGING`, `DEV`, `TEST`).
- **1-Click Copy**: Copies the full decrypted key to your clipboard on demand.
- **1-Click Auto-Fill**: Automatically detects and injects the API key into the active web page's input or password field (e.g. on OpenAI Platform, Google AI Studio, Anthropic Console, AWS, etc.).
- **Automatic Audit Logging**: Every key accessed or auto-filled is automatically recorded in the vault's usage history.

---

## 📥 Installation Instructions

1. Open your browser and navigate to the Extensions page:
   - **Google Chrome**: `chrome://extensions/`
   - **Microsoft Edge**: `edge://extensions/`
   - **Brave**: `brave://extensions/`
2. Enable **Developer mode** (toggle switch in the top-right corner).
3. Click **Load unpacked**.
4. Select the directory:
   ```
   d:\Project\Proffessional_Projects\D's API saver\extensions\chrome_extension
   ```
5. The extension icon **D's API Saver Companion** will now appear in your browser toolbar. Pin it for quick access!

---

## 🔑 Pairing with the Desktop Vault

1. Open **D's API Saver** desktop app and unlock your vault.
2. Click **Settings** (gear icon in the top right).
3. Under **Browser Extension Bridge**:
   - Turn **Enable Bridge** ON.
   - Click the **Copy** icon next to the local access token.
4. Click the **D's API Saver Companion** extension icon in your browser toolbar.
5. Paste your local access token and click **Connect Vault**. The app and browser must run on the same device.
6. The extension will turn **Green ("Unlocked")** and display all your API keys ready to use!
