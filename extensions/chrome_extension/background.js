const DEFAULT_HOST = '127.0.0.1';
const DEFAULT_PORT = 41233;

function sendCloudAddKey(pin, keyData, timeoutMs = 7000) {
  return Promise.reject(new Error('Cloud relay is disabled for security.'));
}

const inflightSaves = new Map(); // keySignature -> Promise

async function saveKeyToVault(keyData) {
  const settings = await chrome.storage.local.get(['pairingToken', 'bridgeHost', 'bridgePort']);
  const pin = (settings.pairingToken || '').trim().replace(/[\s-]+/g, '');
  const host = settings.bridgeHost || DEFAULT_HOST;
  const port = settings.bridgePort || DEFAULT_PORT;

  if (!pin) {
    throw new Error('Companion extension is not paired yet. Open the extension and enter your 6-digit PIN or access token.');
  }

  // Ensure key has a stable client-side id so all layers can deduplicate
  if (!keyData.id) {
    keyData.id = 'key_' + Date.now() + '_' + Math.random().toString(36).substring(2, 9);
  }

  const keySignature = `${keyData.service || ''}::${keyData.keyValue || ''}`;
  if (inflightSaves.has(keySignature)) {
    console.log('[Background] Deduplicating in-flight save for:', keySignature);
    return await inflightSaves.get(keySignature);
  }

  const savePromise = (async () => {
    // 1. If host is localhost/127.0.0.1, try local HTTP first for instant zero-latency save
    const isLocalhost = host === '127.0.0.1' || host === 'localhost';
    if (isLocalhost) {
      try {
        const httpUrl = `http://${host}:${port}/keys`;
        const res = await fetch(httpUrl, {
          method: 'POST',
          headers: {
            'Authorization': `Bearer ${pin}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify(keyData),
        });
        if (res.ok) {
          return await res.json();
        }
      } catch (_) {
        // Continue to the standard local request path to report the error.
      }
    }

    // The cloud transport is disabled; retry the local endpoint for a useful error.
    try {
      const res = await sendCloudAddKey(pin, keyData, 7000);
      if (res && res.status === 201 && res.success) {
        return res;
      }
      if (res && res.error) throw new Error(res.error);
    } catch (cloudErr) {
      console.warn('[Background] Cloud add failed, trying local HTTP fallback...', cloudErr.message);
    }

    // Retry Local HTTP if the first request could not connect.
    const httpUrl = `http://${host}:${port}/keys`;
    const response = await fetch(httpUrl, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${pin}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(keyData),
    });

    if (!response.ok) {
      const errText = await response.text();
      throw new Error(`Failed to save key: HTTP ${response.status} ${errText}`);
    }

    return await response.json();
  })();

  inflightSaves.set(keySignature, savePromise);

  try {
    return await savePromise;
  } finally {
    setTimeout(() => {
      inflightSaves.delete(keySignature);
    }, 5000);
  }
}

// Handle messages from content script or popup
chrome.runtime.onMessage.addListener((request, sender, sendResponse) => {
  if (request.action === 'save_detected_key') {
    saveKeyToVault(request.key)
      .then((res) => {
        // Show Chrome notification if supported
        try {
          chrome.notifications.create({
            type: 'basic',
            iconUrl: 'icons/icon48.png',
            title: "D's API Saver",
            message: `Key "${request.key.name}" saved to your vault on phone & desktop!`,
          });
        } catch (_) {}

        sendResponse({ success: true, result: res });
      })
      .catch((err) => {
        sendResponse({ success: false, error: err.message });
      });

    return true; // Keep channel open for async response
  }
});
