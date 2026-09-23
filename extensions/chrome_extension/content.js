// D's API Saver Companion - Content Script: Automatic In-Page API Key Sniffer

(function () {
  'use strict';

  // Prevent double-injection
  if (window.__dsApiSaverContentInjected) return;
  window.__dsApiSaverContentInjected = true;

  const seenKeys = new Set();
  let activePromptElement = null;

  // Regex Patterns for Known AI & Developer API Keys
  const KEY_PATTERNS = [
    { regex: /\b(sk-proj-[a-zA-Z0-9_\-]{30,})\b/g, service: 'OpenAI' },
    { regex: /\b(sk-[a-zA-Z0-9_\-]{30,})\b/g, service: 'OpenAI' },
    { regex: /\b(sk-ant-[a-zA-Z0-9_\-]{30,})\b/g, service: 'Anthropic' },
    { regex: /\b(AIzaSy[a-zA-Z0-9_\-]{33})\b/g, service: 'Google' },
    { regex: /\b((?:ghp|gho|ghu|ghs|ghr|github_pat)_[a-zA-Z0-9_]{30,})\b/g, service: 'GitHub' },
    { regex: /\b(gsk_[a-zA-Z0-9]{40,})\b/g, service: 'Groq' },
    { regex: /\b(sk_(?:live|test)_[a-zA-Z0-9]{24,})\b/g, service: 'Stripe' },
    { regex: /\b(hf_[a-zA-Z0-9]{34,})\b/g, service: 'Hugging Face' },
  ];

  function detectServiceFromDomain() {
    const host = window.location.hostname.toLowerCase();
    if (host.includes('openai.com')) return 'OpenAI';
    if (host.includes('anthropic.com') || host.includes('claude.ai')) return 'Anthropic';
    if (host.includes('google.com') || host.includes('aistudio')) return 'Google';
    if (host.includes('github.com')) return 'GitHub';
    if (host.includes('stripe.com')) return 'Stripe';
    if (host.includes('groq.com')) return 'Groq';
    if (host.includes('huggingface.co')) return 'Hugging Face';
    if (host.includes('supabase.com')) return 'Supabase';
    if (host.includes('pinecone.io')) return 'Pinecone';
    if (host.includes('together.ai')) return 'Together AI';
    if (host.includes('mistral.ai')) return 'Mistral';
    if (host.includes('cohere.com')) return 'Cohere';
    if (host.includes('aws.amazon.com')) return 'AWS';
    
    // Fallback: extract domain name capitalized (e.g. platform.example.com -> Example)
    const parts = host.split('.');
    if (parts.length >= 2) {
      const name = parts[parts.length - 2];
      return name.charAt(0).toUpperCase() + name.slice(1);
    }
    return 'Other';
  }

  function findApiKey(text) {
    if (!text || typeof text !== 'string') return null;
    const clean = text.trim();
    if (clean.length < 20 || clean.length > 300) return null;

    // Check specific known formats first
    for (const p of KEY_PATTERNS) {
      const match = clean.match(p.regex);
      if (match && match[0]) {
        return {
          key: match[0],
          service: p.service,
        };
      }
    }

    // Generic high-entropy key pattern check (alphanumeric + symbols, min 32 chars)
    if (/^[a-zA-Z0-9_\-\.]{32,120}$/.test(clean) && !clean.includes(' ') && !clean.includes('/')) {
      return {
        key: clean,
        service: detectServiceFromDomain(),
      };
    }

    return null;
  }

  function maskKey(key) {
    if (key.length <= 10) return '••••••••';
    return key.substring(0, 6) + '••••••••' + key.substring(key.length - 4);
  }

  function showSnifferPrompt(detected) {
    if (seenKeys.has(detected.key)) return;
    seenKeys.add(detected.key);

    if (activePromptElement) {
      activePromptElement.remove();
      activePromptElement = null;
    }

    const service = detected.service || detectServiceFromDomain();
    const dateStr = new Date().toLocaleDateString('en-US', { month: 'short', day: 'numeric' });
    const defaultName = `${service} Key (${dateStr})`;

    const card = document.createElement('div');
    card.id = 'ds-api-saver-sniff-prompt';
    card.innerHTML = `
      <div class="ds-sniff-header">
        <div class="ds-sniff-brand">
          <div class="ds-sniff-icon">🔑</div>
          <span class="ds-sniff-title">D's API Saver</span>
        </div>
        <button class="ds-sniff-close" id="ds-sniff-close-btn" title="Dismiss">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
            <line x1="18" y1="6" x2="6" y2="18"></line>
            <line x1="6" y1="6" x2="18" y2="18"></line>
          </svg>
        </button>
      </div>
      <div class="ds-sniff-body">
        <p class="ds-sniff-alert-text">
          New <span class="ds-sniff-service-badge">${escapeHtml(service)}</span> API Key detected! Save to your vault on phone & PC?
        </p>
        <div class="ds-sniff-preview-box">${escapeHtml(maskKey(detected.key))}</div>
        <div class="ds-sniff-form-group">
          <label class="ds-sniff-label">Key Name</label>
          <input type="text" class="ds-sniff-input" id="ds-sniff-name" value="${escapeHtml(defaultName)}" />
        </div>
        <div class="ds-sniff-form-group">
          <label class="ds-sniff-label">Environment</label>
          <select class="ds-sniff-select" id="ds-sniff-env">
            <option value="prod" selected>Production (prod)</option>
            <option value="dev">Development (dev)</option>
            <option value="staging">Staging (staging)</option>
            <option value="test">Testing (test)</option>
          </select>
        </div>
      </div>
      <div class="ds-sniff-footer">
        <button class="ds-sniff-btn ds-sniff-btn-dismiss" id="ds-sniff-dismiss-btn">Dismiss</button>
        <button class="ds-sniff-btn ds-sniff-btn-save" id="ds-sniff-save-btn">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
            <path d="M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2z"></path>
            <polyline points="17 21 17 13 7 13 7 21"></polyline>
            <polyline points="7 3 7 8 15 8"></polyline>
          </svg>
          Save to Vault
        </button>
      </div>
    `;

    document.body.appendChild(card);
    activePromptElement = card;

    const nameInput = card.querySelector('#ds-sniff-name');
    const envSelect = card.querySelector('#ds-sniff-env');
    const closeBtn = card.querySelector('#ds-sniff-close-btn');
    const dismissBtn = card.querySelector('#ds-sniff-dismiss-btn');
    const saveBtn = card.querySelector('#ds-sniff-save-btn');

    const removePrompt = () => {
      if (card.parentNode) {
        card.style.animation = 'none';
        card.style.opacity = '0';
        card.style.transform = 'translateY(-15px)';
        card.style.transition = 'all 0.25s ease';
        setTimeout(() => {
          if (card.parentNode) card.remove();
          if (activePromptElement === card) activePromptElement = null;
        }, 250);
      }
    };

    closeBtn.addEventListener('click', removePrompt);
    dismissBtn.addEventListener('click', removePrompt);

    let isSaving = false;
    saveBtn.addEventListener('click', async () => {
      if (isSaving) return;
      isSaving = true;
      saveBtn.disabled = true;
      saveBtn.textContent = 'Saving...';
      if (closeBtn) closeBtn.style.pointerEvents = 'none';
      if (dismissBtn) dismissBtn.disabled = true;

      const clientKeyId = 'key_' + Date.now() + '_' + Math.random().toString(36).substring(2, 9);
      const keyPayload = {
        id: clientKeyId,
        name: (nameInput.value || defaultName).trim(),
        service: service,
        keyValue: detected.key,
        environment: envSelect.value || 'prod',
      };

      const handleError = (msg) => {
        isSaving = false;
        if (msg && msg.toLowerCase().includes('context invalidated')) {
          card.innerHTML = `
            <div class="ds-sniff-header">
              <div class="ds-sniff-brand">
                <div class="ds-sniff-icon">🔄</div>
                <span class="ds-sniff-title">Extension Reloaded</span>
              </div>
              <button class="ds-sniff-close" id="ds-sniff-close-btn" title="Dismiss">×</button>
            </div>
            <div class="ds-sniff-body" style="padding: 14px;">
              <p style="font-size: 12px; color: #cbd5e1; margin: 0 0 12px 0; line-height: 1.4;">
                The extension was recently reloaded in your browser. Please refresh this page to reconnect with the vault.
              </p>
              <button class="ds-sniff-btn ds-sniff-btn-save" id="ds-sniff-reload-page-btn" style="width: 100%;">
                Refresh Page (F5)
              </button>
            </div>
          `;
          card.querySelector('#ds-sniff-close-btn')?.addEventListener('click', removePrompt);
          card.querySelector('#ds-sniff-reload-page-btn')?.addEventListener('click', () => {
            window.location.reload();
          });
        } else {
          saveBtn.disabled = false;
          saveBtn.textContent = 'Retry Save';
          if (closeBtn) closeBtn.style.pointerEvents = 'auto';
          if (dismissBtn) dismissBtn.disabled = false;
          alert("D's API Saver: " + (msg || 'Failed to save key'));
        }
      };

      try {
        if (!chrome.runtime?.id) {
          handleError('Extension context invalidated');
          return;
        }

        chrome.runtime.sendMessage(
          { action: 'save_detected_key', key: keyPayload },
          (response) => {
            if (chrome.runtime.lastError) {
              handleError(chrome.runtime.lastError.message || 'Extension context invalidated');
              return;
            }
            if (response && response.success) {
              card.innerHTML = `
                <div class="ds-sniff-success">
                  <div style="font-size: 28px;">✅</div>
                  <div>Saved to D's API Saver Vault!</div>
                  <div style="font-size: 11px; color: #94a3b8; font-weight: normal;">Synced to mobile and desktop</div>
                </div>
              `;
              setTimeout(removePrompt, 2200);
            } else {
              const err = (response && response.error) ? response.error : 'Failed to save key';
              handleError(err);
            }
          }
        );
      } catch (err) {
        handleError(err ? err.message : 'Unknown error');
      }
    });
  }

  // --- Trigger 1: Copy Event Sniffer ---
  document.addEventListener('copy', (e) => {
    try {
      let selectedText = window.getSelection() ? window.getSelection().toString() : '';
      if (!selectedText && e.clipboardData) {
        selectedText = e.clipboardData.getData('text/plain') || '';
      }

      const detected = findApiKey(selectedText);
      if (detected) {
        showSnifferPrompt(detected);
      }
    } catch (_) {}
  });

  // --- Trigger 2: DOM Modal / Dialog Mutation Observer ---
  let debounceTimer = null;
  const observer = new MutationObserver(() => {
    clearTimeout(debounceTimer);
    debounceTimer = setTimeout(scanDomForNewKeys, 700);
  });

  observer.observe(document.body, {
    childList: true,
    subtree: true,
  });

  function scanDomForNewKeys() {
    try {
      // Look for inputs, textareas, code blocks, or elements with "key" in class or id
      const candidates = document.querySelectorAll(
        'input[readonly], input[type="text"], code, pre, span, div[role="dialog"]'
      );

      for (const el of candidates) {
        // Skip hidden or our own prompt
        if (el.closest('#ds-api-saver-sniff-prompt')) continue;
        if (el.offsetWidth === 0 && el.offsetHeight === 0) continue;

        const val = el.value || el.innerText || '';
        const detected = findApiKey(val);
        if (detected) {
          showSnifferPrompt(detected);
          break;
        }
      }
    } catch (_) {}
  }

  function escapeHtml(str) {
    return (str || '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#039;');
  }

  // Initial scan after load
  setTimeout(scanDomForNewKeys, 1500);
})();
