# Privacy Policy

**Effective Date:** September 14, 2026  
**Last Updated:** September 14, 2026  
**Application:** D's API Saver (API Key Manager)

This Privacy Policy describes how **D's API Saver** ("we", "us", or "our") handles your information when you use our mobile application (the "Application" or "App").

We believe in **radical privacy and zero telemetry**. The Application is built from the ground up as a zero-knowledge, offline-first tool.

---

## 1. Summary of Core Principles

- **No Remote Tracking:** We do not collect, store, or sell any personal information, usage metrics, analytics, or behavioral telemetry.
- **Zero Cloud Storage:** Your vaults, keys, master password, and configurations remain strictly on your local device. We have no access to them.
- **Local Cryptography:** All data is encrypted locally using Argon2id key derivation and AES-256-GCM authenticated encryption.
- **Direct Third-Party Verification:** When you choose to test an API key, the request is dispatched directly from your device to the designated provider endpoint without intermediate relays.

---

## 2. Information Handled by the Application

### 2.1 Locally Stored Credentials (Vault Data)
- **What is stored:** Service names, API keys, environment tags, notes, expiration dates, folder structures, and usage logs.
- **Where it is stored:** Exclusively inside your device's isolated application sandbox (`flutter_secure_storage` and local private files).
- **Security:** All vault content is encrypted at rest using AES-256-GCM. Decryption keys are derived from your master password using Argon2id. We cannot access or decrypt this data under any circumstances.

### 2.2 Biometric Authentication Data
- When you enable biometric login, the Application communicates solely with native Android biometric APIs (`BiometricPrompt` via `local_auth`).
- We **never** access, read, or transmit your biometric identifiers (fingerprint, facial data). The Android operating system performs verification internally and returns only a binary success or failure confirmation.

### 2.3 Clipboard Data
- If you use one-tap copying or enable clipboard scanning on app resume, clipboard text is evaluated locally in memory.
- The clipboard text is never stored permanently unless you explicitly choose to save it as a new API key.
- If enabled, the clipboard auto-clear timer purges the clipboard from memory after 30 seconds.

### 2.4 Outgoing Network Traffic
The Application uses internet connectivity for two specific purposes:
1. **Endpoint Validation ("Test Key"):** When you tap "Test Key", the app makes a direct outbound HTTPS request to the respective provider (e.g., `api.openai.com`, `api.anthropic.com`, `generativelanguage.googleapis.com`, `api.groq.com`, etc.). No data is transmitted to us.
2. **Android Home-screen Widget:** The widget communicates through local Android system IPC mechanisms to update masked key statuses on your device home-screen.

---

## 3. Data Retention and Deletion

Because all data resides exclusively on your local device:
- **Deletion via Settings:** You can delete individual keys, folders, or vaults at any time within the app.
- **Dead-Man's Switch:** If enabled in Settings, vault data is permanently wiped if not unlocked within your chosen duration.
- **App Uninstallation:** Removing the Application from your Android device immediately and irreversibly deletes all stored vaults and encryption keys.

---

## 4. Children's Privacy

The Application does not knowingly collect or solicit personal information from children under the age of 13. Since no personal data is collected or transmitted to remote servers, the App is fully compliant with child privacy regulations including COPPA and GDPR-K.

---

## 5. Third-Party Services

When you use the Application to interact with third-party AI model providers, their respective privacy policies govern the data received at their endpoints:
- OpenAI: [https://openai.com/policies/privacy-policy](https://openai.com/policies/privacy-policy)
- Anthropic: [https://www.anthropic.com/privacy](https://www.anthropic.com/privacy)
- Google: [https://policies.google.com/privacy](https://policies.google.com/privacy)
- Groq: [https://groq.com/privacy/](https://groq.com/privacy/)
- Mistral AI: [https://mistral.ai/terms/](https://mistral.ai/terms/)
- Hugging Face: [https://huggingface.co/privacy](https://huggingface.co/privacy)
- Cohere: [https://cohere.com/privacy](https://cohere.com/privacy)
- GitHub: [https://docs.github.com/en/site-policy/privacy-policies](https://docs.github.com/en/site-policy/privacy-policies)

---

## 6. Changes to This Privacy Policy

We may update our Privacy Policy periodically. The latest version will always be accessible through the application repository and hosted documentation pages with the updated "Last Updated" timestamp.

---

## 7. Contact Us

If you have any questions or requests concerning this Privacy Policy, please contact:

- **Application:** D's API Saver
- **Package ID:** `com.apikeymanager.api_key_manager`
- **Email:** [pradeep.support@apikeymanager.com](mailto:pradeep.support@apikeymanager.com)
- **GitHub:** [https://github.com/Pradeep3072/D-s-API-saver](https://github.com/Pradeep3072/D-s-API-saver)
