const DEFAULT_HOST = '127.0.0.1';
const DEFAULT_PORT = 41233;

let currentToken = '';
let currentHost = DEFAULT_HOST;
let currentPort = DEFAULT_PORT;
let allKeys = [];
let activeTransport = 'local';

// DOM Elements
const pill = document.getElementById('status-pill');
const statusText = document.getElementById('status-text');
const toastEl = document.getElementById('toast');

const viewPairing = document.getElementById('view-pairing');
const viewLocked = document.getElementById('view-locked');
const viewDisconnected = document.getElementById('view-disconnected');
const viewKeys = document.getElementById('view-keys');

const tokenInput = document.getElementById('pairing-token-input');
const hostInput = document.getElementById('bridge-host-input');
const portInput = document.getElementById('bridge-port-input');
const savePairingBtn = document.getElementById('save-pairing-btn');
const cancelPairingBtn = document.getElementById('cancel-pairing-btn');
const settingsToggleBtn = document.getElementById('settings-toggle-btn');
const retryConnectBtn = document.getElementById('retry-connect-btn');
const editPairingBtn = document.getElementById('edit-pairing-btn');
const refreshLockedBtn = document.getElementById('refresh-locked-btn');
const refreshKeysBtn = document.getElementById('refresh-keys-btn');

const searchInput = document.getElementById('search-input');
const clearSearchBtn = document.getElementById('clear-search-btn');
const keysContainer = document.getElementById('keys-container');
const noKeysMessage = document.getElementById('no-keys-message');
const keyCounter = document.getElementById('key-counter');

// Suggested & Add Key Modal DOM
const suggestedSection = document.getElementById('suggested-section');
const suggestedDomainText = document.getElementById('suggested-domain-text');
const suggestedKeysContainer = document.getElementById('suggested-keys-container');
const allKeysHeader = document.getElementById('all-keys-header');

const openAddKeyBtn = document.getElementById('open-add-key-btn');
const modalAddKey = document.getElementById('modal-add-key');
const closeAddModalBtn = document.getElementById('close-add-modal-btn');
const cancelAddBtn = document.getElementById('cancel-add-btn');
const saveNewKeyBtn = document.getElementById('save-new-key-btn');
const newKeyName = document.getElementById('new-key-name');
const newKeyService = document.getElementById('new-key-service');
const newKeyValue = document.getElementById('new-key-value');
const newKeyEnv = document.getElementById('new-key-env');

let currentTabDomain = '';
let currentTabService = '';

// --- Initialization ---
document.addEventListener('DOMContentLoaded', async () => {
  setupEventListeners();
  await loadSettings();
  await detectCurrentTab();
  if (!currentToken) {
    showView('pairing');
    cancelPairingBtn.classList.add('hidden');
  } else {
    await checkBridgeStatus();
  }
});

async function detectCurrentTab() {
  try {
    const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
    if (tab && tab.url) {
      const url = new URL(tab.url);
      currentTabDomain = url.hostname.toLowerCase();
      currentTabService = mapDomainToService(currentTabDomain);
    }
  } catch (_) {}
}

function mapDomainToService(domain) {
  if (!domain) return '';
  if (domain.includes('openai.com')) return 'OpenAI';
  if (domain.includes('anthropic.com') || domain.includes('claude.ai')) return 'Anthropic';
  if (domain.includes('google.com') || domain.includes('aistudio')) return 'Google';
  if (domain.includes('github.com')) return 'GitHub';
  if (domain.includes('stripe.com')) return 'Stripe';
  if (domain.includes('groq.com')) return 'Groq';
  if (domain.includes('huggingface.co')) return 'Hugging Face';
  if (domain.includes('supabase.com')) return 'Supabase';
  if (domain.includes('pinecone.io')) return 'Pinecone';
  if (domain.includes('together.ai')) return 'Together AI';
  if (domain.includes('mistral.ai')) return 'Mistral';
  if (domain.includes('cohere.com')) return 'Cohere';
  if (domain.includes('aws.amazon.com')) return 'AWS';
  return '';
}

function setupEventListeners() {
  savePairingBtn.addEventListener('click', savePairing);
  cancelPairingBtn.addEventListener('click', () => checkBridgeStatus());
  settingsToggleBtn.addEventListener('click', toggleSettings);
  retryConnectBtn.addEventListener('click', checkBridgeStatus);
  editPairingBtn.addEventListener('click', () => showView('pairing'));
  refreshLockedBtn.addEventListener('click', checkBridgeStatus);
  refreshKeysBtn.addEventListener('click', () => {
    checkBridgeStatus();
    showToast('Synced with vault');
  });

  if (openAddKeyBtn) openAddKeyBtn.addEventListener('click', openAddKeyModal);
  if (closeAddModalBtn) closeAddModalBtn.addEventListener('click', closeAddKeyModal);
  if (cancelAddBtn) cancelAddBtn.addEventListener('click', closeAddKeyModal);
  if (saveNewKeyBtn) saveNewKeyBtn.addEventListener('click', handleSaveNewKey);

  if (modalAddKey) {
    modalAddKey.addEventListener('click', (e) => {
      if (e.target === modalAddKey) closeAddKeyModal();
    });
  }

  const handleEnterInAddModal = (e) => {
    if (e.key === 'Enter') {
      e.preventDefault();
      handleSaveNewKey();
    }
  };
  if (newKeyName) newKeyName.addEventListener('keydown', handleEnterInAddModal);
  if (newKeyService) newKeyService.addEventListener('keydown', handleEnterInAddModal);
  if (newKeyValue) newKeyValue.addEventListener('keydown', handleEnterInAddModal);

  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') closeAddKeyModal();
  });

  searchInput.addEventListener('input', (e) => {
    const val = e.target.value;
    clearSearchBtn.classList.toggle('hidden', val.length === 0);
    filterAndRenderKeys(val);
  });

  clearSearchBtn.addEventListener('click', () => {
    searchInput.value = '';
    clearSearchBtn.classList.add('hidden');
    filterAndRenderKeys('');
  });

  if (tokenInput) {
    tokenInput.addEventListener('input', () => {
      tokenInput.classList.toggle('is-long-token', tokenInput.value.trim().length > 8);
    });
  }
}

async function loadSettings() {
  const result = await chrome.storage.local.get(['pairingToken', 'bridgeHost', 'bridgePort']);
  currentToken = result.pairingToken || '';
  currentHost = result.bridgeHost || DEFAULT_HOST;
  currentPort = result.bridgePort || DEFAULT_PORT;

  tokenInput.value = currentToken;
  tokenInput.classList.toggle('is-long-token', currentToken.trim().length > 8);
  if (hostInput) hostInput.value = currentHost;
  if (portInput) portInput.value = currentPort;
}

function getLocalBaseUrl() {
  const host = currentHost || DEFAULT_HOST;
  const port = currentPort || DEFAULT_PORT;
  return `http://${host}:${port}`;
}

// --- View State Management ---
function showView(viewName) {
  viewPairing.classList.add('hidden');
  viewLocked.classList.add('hidden');
  viewDisconnected.classList.add('hidden');
  viewKeys.classList.add('hidden');

  if (viewName === 'pairing') {
    viewPairing.classList.remove('hidden');
    cancelPairingBtn.classList.toggle('hidden', !currentToken);
  } else if (viewName === 'locked') {
    viewLocked.classList.remove('hidden');
  } else if (viewName === 'disconnected') {
    viewDisconnected.classList.remove('hidden');
  } else if (viewName === 'keys') {
    viewKeys.classList.remove('hidden');
  }
}

function updateStatusBadge(status) {
  pill.className = `status-pill ${status}`;
  if (status === 'connected') {
    statusText.textContent = 'Unlocked';
  } else if (status === 'locked') {
    statusText.textContent = 'Locked';
  } else if (status === 'connecting') {
    statusText.textContent = 'Connecting...';
  } else {
    statusText.textContent = 'Disconnected';
  }
}

function toggleSettings() {
  if (!viewPairing.classList.contains('hidden')) {
    checkBridgeStatus();
  } else {
    tokenInput.value = currentToken;
    if (hostInput) hostInput.value = currentHost;
    if (portInput) portInput.value = currentPort;
    showView('pairing');
  }
}

function sendCloudRequest(pin, action, extra = {}, timeoutMs = 6000) {
  return Promise.reject(new Error('Cloud relay is disabled for security.'));
}

// --- Local Bridge Communication ---

async function checkBridgeStatus() {
  if (!currentToken) {
    showView('pairing');
    updateStatusBadge('disconnected');
    return;
  }

  updateStatusBadge('connecting');

  // Legacy cloud transport is disabled; the local bridge is the only transport.
  try {
    const cloudRes = await sendCloudRequest(currentToken, 'status', {}, 5000);
    if (cloudRes.status === 401) {
      updateStatusBadge('disconnected');
      showToast('Incorrect PIN or access token.');
      showView('pairing');
      return;
    }

    if (cloudRes.status === 'locked') {
      activeTransport = 'cloud';
      updateStatusBadge('locked');
      showView('locked');
    } else if (cloudRes.status === 'unlocked') {
      activeTransport = 'cloud';
      updateStatusBadge('connected');
      showView('keys');
      await fetchKeys();
    }
    return;
  } catch (cloudErr) {
    console.log('Cloud relay not responding, trying local HTTP fallback...', cloudErr.message);
  }

  // Connect to the local HTTP server.
  try {
    const response = await fetch(`${getLocalBaseUrl()}/status`, {
      method: 'GET',
      headers: {
        'Authorization': `Bearer ${currentToken}`,
      },
      signal: AbortSignal.timeout(3500),
    });

    if (response.status === 401) {
      updateStatusBadge('disconnected');
      showToast('Incorrect PIN or access token.');
      showView('pairing');
      return;
    }

    if (!response.ok) throw new Error(`HTTP ${response.status}`);

    const data = await response.json();
    if (data.status === 'locked') {
      activeTransport = 'local';
      updateStatusBadge('locked');
      showView('locked');
    } else if (data.status === 'unlocked') {
      activeTransport = 'local';
      updateStatusBadge('connected');
      showView('keys');
      showToast('Connected to vault!');
      await fetchKeys();
    }
  } catch (localErr) {
    updateStatusBadge('disconnected');
    showView('disconnected');
    showToast('Cannot connect to app. Check Bridge / USB.');
  }
}

async function fetchKeys() {
  // If local connection is active, fetch from local directly for instant UI update
  if (activeTransport === 'local') {
    try {
      const response = await fetch(`${getLocalBaseUrl()}/keys`, {
        headers: {
          'Authorization': `Bearer ${currentToken}`,
        },
        signal: AbortSignal.timeout(4000),
      });

      if (response.status === 403) {
        updateStatusBadge('locked');
        showView('locked');
        return;
      }

      if (response.ok) {
        allKeys = await response.json();
        keyCounter.textContent = `${allKeys.length} key${allKeys.length === 1 ? '' : 's'}`;
        filterAndRenderKeys(searchInput.value);
        return;
      }
    } catch (_) {}
  }

  // 1. Try Cloud Relay
  try {
    const res = await sendCloudRequest(currentToken, 'keys', {}, 5000);
    if (res.status === 403) {
      updateStatusBadge('locked');
      showView('locked');
      return;
    }
    if (res && Array.isArray(res.keys)) {
      allKeys = res.keys;
      keyCounter.textContent = `${allKeys.length} key${allKeys.length === 1 ? '' : 's'}`;
      filterAndRenderKeys(searchInput.value);
      return;
    }
  } catch (cloudErr) {
    console.warn('Cloud fetchKeys failed, trying local fallback:', cloudErr.message);
  }

  // 2. Fallback to Local HTTP
  try {
    const response = await fetch(`${getLocalBaseUrl()}/keys`, {
      headers: {
        'Authorization': `Bearer ${currentToken}`,
      },
      signal: AbortSignal.timeout(4000),
    });

    if (response.status === 403) {
      updateStatusBadge('locked');
      showView('locked');
      return;
    }

    if (!response.ok) throw new Error(`HTTP ${response.status}`);

    allKeys = await response.json();
    keyCounter.textContent = `${allKeys.length} key${allKeys.length === 1 ? '' : 's'}`;
    filterAndRenderKeys(searchInput.value);
  } catch (e) {
    showToast('Failed to load keys');
  }
}

async function savePairing() {
  const rawToken = tokenInput.value.trim();
  const token = rawToken.replace(/[\s-]+/g, '');
  const host = (hostInput ? hostInput.value.trim() : '') || DEFAULT_HOST;
  const port = parseInt(portInput ? portInput.value : DEFAULT_PORT, 10) || DEFAULT_PORT;

  if (!token) {
    showToast('Please enter your 6-digit PIN or access token.');
    return;
  }

  currentToken = token;
  currentHost = host;
  currentPort = port;
  await chrome.storage.local.set({
    pairingToken: token,
    bridgeHost: host,
    bridgePort: port,
  });

  showToast('Connecting...');
  await checkBridgeStatus();
}

// --- Render Keys & Domain-Aware Suggestions ---
function createKeyCard(key) {
  const card = document.createElement('div');
  card.className = 'key-card';

  const env = (key.environment || 'dev').toLowerCase();
  const envClass = ['prod', 'staging', 'dev', 'test'].includes(env) ? env : 'other';
  const initial = (key.service && key.service[0]) ? key.service[0].toUpperCase() : 'K';

  card.innerHTML = `
    <div class="card-top">
      <div class="card-title-group">
        <div class="service-avatar">${escapeHtml(initial)}</div>
        <div class="name-col">
          <div class="key-name" title="${escapeHtml(key.name)}">${escapeHtml(key.name)}</div>
          <div class="key-service">${escapeHtml(key.service)}</div>
        </div>
      </div>
      <span class="env-badge ${envClass}">${escapeHtml(env.toUpperCase())}</span>
    </div>
    <div class="card-bottom">
      <span class="key-preview">${escapeHtml(key.preview || '••••••••')}</span>
      <div class="card-actions">
        <button class="btn-action fill-btn" data-id="${escapeHtml(key.id)}" data-name="${escapeHtml(key.name)}" title="Auto-Fill into Web Page">
          <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
            <polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"/>
          </svg>
          Fill
        </button>
        <button class="btn-action copy-btn" data-id="${escapeHtml(key.id)}" data-name="${escapeHtml(key.name)}" title="Copy Plaintext API Key">
          <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
            <rect x="9" y="9" width="13" height="13" rx="2" ry="2"/>
            <path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"/>
          </svg>
          Copy
        </button>
      </div>
    </div>
  `;

  const copyBtn = card.querySelector('.copy-btn');
  copyBtn.addEventListener('click', () => copyKey(key.id, key.name));

  const fillBtn = card.querySelector('.fill-btn');
  fillBtn.addEventListener('click', () => autoFillKey(key.id, key.name));

  return card;
}

function filterAndRenderKeys(query) {
  const q = (query || '').toLowerCase().trim();
  const filtered = allKeys.filter(k => {
    return (
      k.name.toLowerCase().includes(q) ||
      k.service.toLowerCase().includes(q) ||
      (k.environment && k.environment.toLowerCase().includes(q))
    );
  });

  keysContainer.innerHTML = '';
  if (suggestedKeysContainer) suggestedKeysContainer.innerHTML = '';

  if (filtered.length === 0) {
    if (suggestedSection) suggestedSection.classList.add('hidden');
    if (allKeysHeader) allKeysHeader.classList.add('hidden');
    noKeysMessage.classList.remove('hidden');
    return;
  }
  noKeysMessage.classList.add('hidden');

  // Check for domain-aware suggestions when not actively searching
  let suggested = [];
  let other = filtered;

  if (!q && currentTabDomain) {
    const matchTerm = (currentTabService || '').toLowerCase();
    suggested = filtered.filter(k => {
      const s = (k.service || '').toLowerCase();
      const n = (k.name || '').toLowerCase();
      if (matchTerm && (s.includes(matchTerm) || n.includes(matchTerm))) return true;
      if (currentTabDomain.includes(s) && s.length > 2) return true;
      return false;
    });

    if (suggested.length > 0) {
      const suggestedIds = new Set(suggested.map(k => k.id));
      other = filtered.filter(k => !suggestedIds.has(k.id));
    }
  }

  if (suggested.length > 0 && suggestedSection) {
    suggestedSection.classList.remove('hidden');
    if (suggestedDomainText) {
      suggestedDomainText.textContent = `Suggested for ${currentTabService || currentTabDomain}`;
    }
    suggested.forEach(key => {
      suggestedKeysContainer.appendChild(createKeyCard(key));
    });

    if (allKeysHeader) {
      allKeysHeader.classList.toggle('hidden', other.length === 0);
    }
  } else {
    if (suggestedSection) suggestedSection.classList.add('hidden');
    if (allKeysHeader) allKeysHeader.classList.add('hidden');
  }

  other.forEach(key => {
    keysContainer.appendChild(createKeyCard(key));
  });
}

// --- Manual Add Key Modal Handlers ---
function openAddKeyModal() {
  if (!modalAddKey) return;
  newKeyName.value = '';
  newKeyService.value = currentTabService || '';
  newKeyValue.value = '';
  newKeyEnv.value = 'prod';
  modalAddKey.classList.remove('hidden');
  newKeyName.focus();
}

function closeAddKeyModal() {
  if (modalAddKey) modalAddKey.classList.add('hidden');
}

let isSavingKey = false;

async function handleSaveNewKey() {
  if (isSavingKey) return;

  const name = newKeyName.value.trim();
  const service = newKeyService.value.trim() || 'Other';
  const keyValue = newKeyValue.value.trim();
  const environment = newKeyEnv.value || 'prod';

  if (!name || !keyValue) {
    showToast('Name and Key Secret are required');
    return;
  }

  isSavingKey = true;
  saveNewKeyBtn.disabled = true;
  saveNewKeyBtn.textContent = 'Saving...';

  // Stable client ID ensures all layers and retries deduplicate to a single vault entry
  const clientKeyId = 'key_' + Date.now() + '_' + Math.random().toString(36).substring(2, 9);
  const keyPayload = { id: clientKeyId, name, service, keyValue, environment };

  try {
    let saved = false;

    // 1. If local connection is active, save directly with zero latency
    if (activeTransport === 'local') {
      try {
        const response = await fetch(`${getLocalBaseUrl()}/keys`, {
          method: 'POST',
          headers: {
            'Authorization': `Bearer ${currentToken}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify(keyPayload),
          signal: AbortSignal.timeout(4000),
        });
        if (response.ok) saved = true;
      } catch (_) {}
    }

    // 2. Try Cloud Relay
    if (!saved) {
      try {
        const res = await sendCloudRequest(currentToken, 'add', { key: keyPayload }, 6000);
        if (res && res.status === 201 && res.success) {
          saved = true;
        }
      } catch (_) {}
    }

    // 3. Fallback to Local HTTP if not already tried
    if (!saved && activeTransport !== 'local') {
      try {
        const response = await fetch(`${getLocalBaseUrl()}/keys`, {
          method: 'POST',
          headers: {
            'Authorization': `Bearer ${currentToken}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify(keyPayload),
        });
        if (response.ok) saved = true;
      } catch (_) {}
    }

    if (saved) {
      closeAddKeyModal();
      showToast(`Saved "${name}" to vault!`);
      await fetchKeys();
    } else {
      showToast('Failed to save key to vault');
    }
  } catch (err) {
    showToast('Error saving key: ' + err.message);
  } finally {
    isSavingKey = false;
    saveNewKeyBtn.disabled = false;
    saveNewKeyBtn.textContent = 'Save to Phone & PC';
  }
}

// --- Key Actions ---
async function fetchKeySecret(keyId) {
  // If local is active, fetch from local directly
  if (activeTransport === 'local') {
    try {
      const res = await fetch(`${getLocalBaseUrl()}/keys/${keyId}`, {
        headers: { 'Authorization': `Bearer ${currentToken}` },
        signal: AbortSignal.timeout(4000),
      });
      if (res.ok) {
        const data = await res.json();
        return data.keyValue;
      }
    } catch (_) {}
  }

  // 1. Try Cloud Relay
  try {
    const res = await sendCloudRequest(currentToken, 'get', { keyId }, 5000);
    if (res && res.key && res.key.keyValue) {
      return res.key.keyValue;
    }
  } catch (err) {
    console.warn('Cloud get key failed:', err.message);
  }

  // 2. Fallback to Local HTTP
  const res = await fetch(`${getLocalBaseUrl()}/keys/${keyId}`, {
    headers: { 'Authorization': `Bearer ${currentToken}` }
  });
  if (!res.ok) throw new Error('Failed to retrieve key value');
  const data = await res.json();
  return data.keyValue;
}

async function copyKey(keyId, keyName) {
  try {
    const secret = await fetchKeySecret(keyId);
    await navigator.clipboard.writeText(secret);
    showToast(`Copied "${keyName}"!`);
  } catch (e) {
    showToast('Error copying key');
  }
}

async function autoFillKey(keyId, keyName) {
  try {
    const secret = await fetchKeySecret(keyId);

    const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
    if (!tab || !tab.id) {
      showToast('No active tab found');
      return;
    }

    await chrome.scripting.executeScript({
      target: { tabId: tab.id },
      func: injectApiKeyIntoActivePage,
      args: [secret]
    });

    showToast(`Filled "${keyName}"!`);
  } catch (e) {
    showToast('Could not inject key');
  }
}

// Script injected into target page
function injectApiKeyIntoActivePage(secretKey) {
  let target = document.activeElement;
  const isInput = target && (target.tagName === 'INPUT' || target.tagName === 'TEXTAREA');

  if (!isInput || target.disabled || target.readOnly) {
    const candidates = Array.from(document.querySelectorAll('input:not([type="hidden"]):not([type="checkbox"]):not([type="radio"]):not([disabled]), textarea:not([disabled])'));
    
    target = candidates.find(el => {
      const matchText = `${el.name} ${el.id} ${el.placeholder} ${el.getAttribute('aria-label') || ''}`.toLowerCase();
      return matchText.includes('key') || matchText.includes('token') || matchText.includes('secret') || matchText.includes('api');
    }) || candidates.find(el => el.type === 'password') || candidates[0];
  }

  if (target) {
    target.focus();
    target.value = secretKey;
    target.dispatchEvent(new Event('input', { bubbles: true }));
    target.dispatchEvent(new Event('change', { bubbles: true }));
    return true;
  }
  return false;
}

// --- Helpers ---
function showToast(msg) {
  toastEl.textContent = msg;
  toastEl.classList.remove('hidden');
  setTimeout(() => {
    toastEl.classList.add('hidden');
  }, 2200);
}

function escapeHtml(str) {
  return (str || '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#039;');
}
