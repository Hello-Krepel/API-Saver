# Terms and Conditions

**Effective Date:** September 14, 2026  
**Last Updated:** September 14, 2026  
**Application:** D's API Saver (API Key Manager)

Please read these Terms and Conditions ("Terms", "Agreement") carefully before downloading, installing, or using the **D's API Saver** mobile application (the "Application" or "App"), operated and provided by the application developers ("we", "us", or "our").

By installing, accessing, or using the Application, you agree to be bound by these Terms. If you do not agree to all terms and conditions set forth herein, do not install or use the Application.

---

## 1. Description of the Application

**D's API Saver** is a privacy-first, offline-capable credential and API key management utility designed primarily for developers, researchers, and AI practitioners. Key functionalities include:
- Local encrypted storage of third-party API keys, tokens, environment variables, and associated metadata.
- Argon2id key derivation combined with AES-256-GCM symmetric vault encryption.
- Biometric authentication (fingerprint / facial recognition) via native device security hardware.
- Optional automated security features such as configurable auto-lock, clipboard auto-clearing, and a configurable dead-man's switch.
- Direct-to-provider endpoint validation ("Test Key") against third-party AI platforms.
- Optional local localhost companion bridge (port 41233) for desktop/browser extension interoperability.
- Android home-screen widget for convenient masked access to favorite keys.

---

## 2. Zero-Knowledge Architecture & Cryptographic Responsibility

### 2.1 Local Storage and Zero Server Custody
The Application operates on a **zero-knowledge, client-side architecture**. We do not operate cloud servers, databases, or user accounts that receive, store, or transmit your master password, encryption keys, or saved API credentials. All cryptographic operations occur exclusively on your local device.

### 2.2 Sole Responsibility for Master Password
- You are solely responsible for memorizing and maintaining the confidentiality of your master password.
- **WRITE IT DOWN OFFLINE:** We strongly advise you to write your master password down on paper and store it in a secure, offline physical location (e.g. safe or physical notebook).
- **NO RECOVERY MECHANISM:** Because your vault is encrypted using keys derived from your master password (Argon2id + AES-256-GCM), **we cannot recover, reset, bypass, or decrypt your vault if you forget your master password.**
- We strongly advise you to create and securely store encrypted backup exports of your vaults in safe, secondary locations.

### 2.3 Dead-Man's Switch Feature
The Application offers an optional "Dead-man Switch" setting designed to permanently and irreversibly erase local vault data if the Application is not unlocked within a specified period (e.g., 30, 60, 90, 180, or 365 days).
- If you enable this feature, **you acknowledge and agree that vault data wiped by this switch cannot be recovered under any circumstances.**
- You accept full liability for any data loss resulting from the activation of the dead-man switch.

---

## 3. Third-Party API Services, Keys, and Billing

### 3.1 Your Third-Party Accounts
The Application allows you to organize and test API keys provided by third-party services (such as OpenAI, Anthropic, Google Gemini, Groq, Mistral AI, Hugging Face, Cohere, OpenRouter, GitHub, and others).
- You are solely responsible for maintaining valid accounts, subscriptions, and payment methods with these third-party providers.
- You must comply with all terms of service, acceptable use policies, and privacy policies established by each respective provider.

### 3.2 Live Endpoint Testing ("Test Key")
When you trigger the "Test Key" feature within the Application:
- The Application sends a lightweight direct HTTP/HTTPS request from your device directly to the official endpoint of the selected service provider to verify validity.
- Requests do **not** route through any intermediary proxy or developer-controlled servers.
- Some providers may incur token usage or nominal billing charges when endpoints are pinged or tested. You agree that **you are solely responsible for all API usage fees, rate limits, overage charges, and account restrictions** incurred through third-party provider accounts.

---

## 4. Local Bridge & Device Permissions

### 4.1 Localhost Companion Bridge
If you enable the optional local bridge feature (running locally on `http://127.0.0.1:41233`), the Application opens a local network socket restricted to your device. You are responsible for ensuring that your local operating environment is secure and that unauthorized local processes do not capture your bridge pairing token.

### 4.2 System Permissions
The Application may request permissions strictly necessary for its advertised features:
- **Biometric Hardware (`USE_BIOMETRIC` / `USE_FINGERPRINT`):** Utilized exclusively by Android OS system APIs to unlock the vault. Biometric biometric templates never leave device secure hardware and are never accessible to the Application.
- **Internet (`INTERNET`):** Used strictly for direct outgoing HTTPS requests to verify API keys when triggered by you and to power widget sync operations. The app transmits no telemetry, advertising data, or personal metrics.
- **Clipboard Access:** Used to facilitate one-tap copying of keys, automatic clipboard clearing, and optional clipboard prompt detection.

---

## 5. Subscriptions and In-App Purchases (Optional Future Features)

### 5.1 Free Core Offering
The core version of the Application is offered free of charge. We may, from time to time, introduce optional premium features, higher tier limits, or advanced integrations via subscription plans or one-time in-app purchases ("In-App Purchases").

### 5.2 Billing via Google Play
All purchases, subscriptions, and financial transactions are processed exclusively through Google Play In-App Billing. We do not collect, process, or store your credit card or financial billing details directly.

### 5.3 Renewals and Cancellations
- Subscriptions, if activated, automatically renew unless canceled at least 24 hours prior to the end of the active billing period.
- You can manage, pause, or cancel your subscription at any time directly within your Google Play account settings under **Payments & subscriptions**.
- Refunds are subject to the official refund policies established by Google Play.

---

## 6. Intellectual Property Rights

1. The Application, including its source code, design, logos, icons, interface elements, and documentation, is protected by copyright, trademark, and other applicable intellectual property laws.
2. You are granted a personal, non-exclusive, non-transferable, revocable license to download, install, and use the Application on compatible Android devices for your personal or internal business purposes in accordance with these Terms.
3. You agree not to:
   - Modify, reverse engineer, decompile, or disassemble the Application binary, except to the extent permitted by applicable law.
   - Use the Application for any unlawful, fraudulent, or malicious purpose.
   - Redistribute, sublicense, rent, or lease the Application without prior written permission.

---

## 7. Disclaimer of Warranties

TO THE MAXIMUM EXTENT PERMITTED BY APPLICABLE LAW, THE APPLICATION IS PROVIDED ON AN **"AS IS"** AND **"AS AVAILABLE"** BASIS, WITHOUT WARRANTIES OF ANY KIND, WHETHER EXPRESS, IMPLIED, STATUTORY, OR OTHERWISE.

WITHOUT LIMITING THE FOREGOING, WE SPECIFICALLY DISCLAIM:
1. ANY IMPLIED WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, TITLE, AND NON-INFRINGEMENT.
2. ANY WARRANTY THAT THE APPLICATION WILL BE UNINTERRUPTED, ERROR-FREE, SECURE, OR FREE FROM VULNERABILITIES, BUGS, VIRUSES, OR DATA LOSS.
3. ANY WARRANTY REGARDING THE ACCURACY, RELIABILITY, OR AVAILABILITY OF THIRD-PARTY API ENDPOINTS OR THIRD-PARTY MODEL RESPONSES.

---

## 8. Limitation of Liability

TO THE FULLEST EXTENT PERMITTED BY LAW, IN NO EVENT SHALL THE DEVELOPERS, AUTHORS, OR CONTRIBUTORS OF D'S API SAVER BE LIABLE FOR ANY INDIRECT, INCIDENTAL, SPECIAL, CONSEQUENTIAL, EXEMPLARY, OR PUNITIVE DAMAGES, INCLUDING BUT NOT LIMITED TO:
- LOSS OF PROFITS, DATA, USE, GOODWILL, OR OTHER INTANGIBLE LOSSES;
- UNAUTHORIZED ACCESS TO OR ALTERATION OF YOUR VAULTS OR API KEYS RESULTING FROM DEVICE COMPROMISE, MALWARE, ROOTING/JAILBREAKING, OR LOSS OF YOUR MASTER PASSWORD;
- FINANCIAL CHARGES INCURRED ON THIRD-PARTY API PROVIDER ACCOUNTS (SUCH AS OPENAI, ANTHROPIC, GOOGLE, ETC.);
- DATA LOSS CAUSED BY HARDWARE FAILURE, OS UPGRADES, UNINSTALLATION, INACTIVITY TIMEOUTS, OR THE DEAD-MAN'S SWITCH;
- ANY INABILITY TO ACCESS OR RETRIEVE STORED KEYS.

OUR TOTAL AGGREGATE LIABILITY ARISING OUT OF OR RELATING TO THESE TERMS OR THE USE OF THE APPLICATION SHALL NOT EXCEED THE AMOUNT PAID BY YOU (IF ANY) TO ACQUIRE THE APPLICATION ON THE GOOGLE PLAY STORE.

---

## 9. Data Deletion and Termination

You may terminate this Agreement at any time by uninstalling and deleting the Application from your device. Upon uninstallation, all locally stored application caches and vaults stored within private application sandboxes are removed in accordance with Android operating system standards. You should export and safely store any necessary backups prior to uninstallation.

---

## 10. Modifications to Terms

We reserve the right to update, modify, or replace these Terms from time to time. Any changes will be indicated by updating the "Last Updated" date at the top of this document. Continued use of the Application after any such changes constitutes your acceptance of the new Terms.

---

## 11. Contact Information

If you have any questions, suggestions, or concerns regarding these Terms and Conditions, please contact:

- **Application Name:** D's API Saver
- **Package:** `com.apikeymanager.api_key_manager`
- **Developer Support:** [pradeep.support@apikeymanager.com](mailto:pradeep.support@apikeymanager.com)
- **Repository / Issues:** [GitHub Issues](https://github.com/Pradeep3072/D-s-API-saver/issues)
