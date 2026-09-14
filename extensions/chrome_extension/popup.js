const DEFAULT_PORT = 41233;
let currentToken = '';
let currentPort = DEFAULT_PORT;
let allKeys = [];

// DOM Elements
const pill = document.getElementById('status-pill');
const statusText = document.getElementById('status-text');
const toastEl = document.getElementById('toast');

const viewPairing = document.getElementById('view-pairing');
const viewLocked = document.getElementById('view-locked');
const viewDisconnected = document.getElementById('view-disconnected');
const viewKeys = document.getElementById('view-keys');

const tokenInput = document.getElementById('pairing-token-input');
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

// --- Initialization ---
document.addEventListener('DOMContentLoaded', async () => {
  setupEventListeners();
  await loadSettings();
  if (!currentToken) {
    showView('pairing');
    cancelPairingBtn.classList.add('hidden');
  } else {
    await checkBridgeStatus();
  }
});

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
}

async function loadSettings() {
  const result = await chrome.storage.local.get(['pairingToken', 'bridgePort']);
  currentToken = result.pairingToken || '';
  currentPort = result.bridgePort || DEFAULT_PORT;

  tokenInput.value = currentToken;
  portInput.value = currentPort;
}

function getBaseUrl() {
  return `http://127.0.0.1:${currentPort}`;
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
  } else {
    statusText.textContent = 'Disconnected';
  }
}

function toggleSettings() {
  if (!viewPairing.classList.contains('hidden')) {
    checkBridgeStatus();
  } else {
    tokenInput.value = currentToken;
    portInput.value = currentPort;
    showView('pairing');
  }
}

// --- Bridge Communication ---
async function checkBridgeStatus() {
  if (!currentToken) {
    showView('pairing');
    updateStatusBadge('disconnected');
    return;
  }

  updateStatusBadge('connecting');
  statusText.textContent = 'Connecting...';

  try {
    const response = await fetch(`${getBaseUrl()}/status`, {
      method: 'GET',
      headers: {
        'Authorization': `Bearer ${currentToken}`,
      },
    });

    if (response.status === 401) {
      updateStatusBadge('disconnected');
      showToast('Invalid pairing token.');
      showView('pairing');
      return;
    }

    if (!response.ok) {
      throw new Error(`HTTP ${response.status}`);
    }

    const data = await response.json();
    if (data.status === 'locked') {
      updateStatusBadge('locked');
      showView('locked');
    } else if (data.status === 'unlocked') {
      updateStatusBadge('connected');
      showView('keys');
      await fetchKeys();
    }
  } catch (err) {
    updateStatusBadge('disconnected');
    showView('disconnected');
  }
}

async function fetchKeys() {
  try {
    const response = await fetch(`${getBaseUrl()}/keys`, {
      headers: {
        'Authorization': `Bearer ${currentToken}`,
      },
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
  const token = tokenInput.value.trim();
  const port = parseInt(portInput.value, 10) || DEFAULT_PORT;

  if (!token) {
    showToast('Please enter a pairing token.');
    return;
  }

  currentToken = token;
  currentPort = port;
  await chrome.storage.local.set({ pairingToken: token, bridgePort: port });

  showToast('Connecting...');
  await checkBridgeStatus();
}

// --- Render Keys ---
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
  if (filtered.length === 0) {
    noKeysMessage.classList.remove('hidden');
    return;
  }
  noKeysMessage.classList.add('hidden');

  filtered.forEach(key => {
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

    keysContainer.appendChild(card);
  });
}

// --- Key Actions ---
async function copyKey(keyId, keyName) {
  try {
    const res = await fetch(`${getBaseUrl()}/keys/${keyId}`, {
      headers: { 'Authorization': `Bearer ${currentToken}` }
    });
    if (!res.ok) throw new Error('Failed to retrieve key value');
    const data = await res.json();

    await navigator.clipboard.writeText(data.keyValue);
    showToast(`Copied "${keyName}"!`);
  } catch (e) {
    showToast('Error copying key');
  }
}

async function autoFillKey(keyId, keyName) {
  try {
    const res = await fetch(`${getBaseUrl()}/keys/${keyId}`, {
      headers: { 'Authorization': `Bearer ${currentToken}` }
    });
    if (!res.ok) throw new Error('Failed to retrieve key value');
    const data = await res.json();
    const secret = data.keyValue;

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
  // 1. Try active / focused element first
  let target = document.activeElement;
  const isInput = target && (target.tagName === 'INPUT' || target.tagName === 'TEXTAREA');

  // 2. If active element isn't an input, look for password or api key inputs
  if (!isInput || target.disabled || target.readOnly) {
    const candidates = Array.from(document.querySelectorAll('input:not([type="hidden"]):not([type="checkbox"]):not([type="radio"]):not([disabled]), textarea:not([disabled])'));
    
    // Prioritize inputs with key / token / secret / password in name/id/placeholder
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
