// Reads a Google Meet call: whether you're in it, who's in it, and who's talking.
//
// Meet's class names are scrambled and change often, so this leans on what's stable:
// participant tiles carry data-participant-id, and the speaking indicator inside a tile
// animates while that person talks, which shows up as a burst of attribute changes. When
// captions are on, the caption region names the speaker directly and is used instead.

const SEND_INTERVAL_MS = 500;
const SPEAKING_WINDOW_MS = 700;
const MIN_MUTATIONS = 3;

const activity = new Map(); // participant id -> recent mutation times

function meetCode() {
  const match = location.pathname.match(/[a-z]{3}-[a-z]{4}-[a-z]{3}/);
  return match ? match[0] : null;
}

function tiles() {
  return [...document.querySelectorAll("[data-participant-id]")];
}

function nameOf(tile) {
  const candidates = tile.querySelectorAll("[data-self-name], .notranslate, [jsname] span");
  for (const element of candidates) {
    const text = (element.getAttribute("data-self-name") || element.textContent || "").trim();
    if (text && text.length < 60 && !/^(more_vert|mic_off|mic_none|keep|frame_person)$/.test(text)) return text;
  }
  return null;
}

function isInCall() {
  // The leave-call button only exists once you've joined.
  return !!document.querySelector('[aria-label*="Leave call" i], [aria-label*="leave call" i]') && tiles().length > 0;
}

function participants() {
  const names = new Set();
  for (const tile of tiles()) {
    const name = nameOf(tile);
    if (name) names.add(name);
  }
  return [...names];
}

function speakersFromCaptions() {
  const region = document.querySelector('[aria-label="Captions" i], [aria-label*="captions" i][role="region"]');
  if (!region) return null;
  const entries = region.querySelectorAll("img + div, [data-speaker-name]");
  const last = entries[entries.length - 1];
  const name = last?.getAttribute?.("data-speaker-name") || last?.textContent?.trim();
  return name ? [name] : [];
}

function speakersFromTiles() {
  const now = Date.now();
  const speaking = new Set();
  for (const tile of tiles()) {
    const id = tile.getAttribute("data-participant-id");
    const times = (activity.get(id) || []).filter((t) => now - t < SPEAKING_WINDOW_MS);
    activity.set(id, times);
    if (times.length >= MIN_MUTATIONS) {
      const name = nameOf(tile);
      if (name) speaking.add(name);
    }
  }
  return [...speaking];
}

const observer = new MutationObserver((mutations) => {
  const now = Date.now();
  for (const mutation of mutations) {
    const tile = mutation.target.closest?.("[data-participant-id]");
    if (!tile || mutation.target === tile) continue;
    const id = tile.getAttribute("data-participant-id");
    const times = activity.get(id) || [];
    times.push(now);
    activity.set(id, times.slice(-20));
  }
});
observer.observe(document.body, { subtree: true, attributes: true, attributeFilter: ["class", "style"] });

let last = "";
let lastSentAt = 0;
setInterval(() => {
  const inCall = isInCall();
  const captions = inCall ? speakersFromCaptions() : null;
  const snapshot = {
    code: meetCode(),
    title: document.title.replace(/^Meet\s*[-–]\s*/, "").trim() || null,
    inCall,
    participants: inCall ? participants() : [],
    speaking: inCall ? captions ?? speakersFromTiles() : [],
    source: captions ? "captions" : "tiles",
  };
  const serialized = JSON.stringify(snapshot);
  const now = Date.now();
  // Send on every change, and every few seconds anyway so Whale knows the call is still on.
  if (serialized === last && now - lastSentAt < 4000) return;
  if (!inCall && last === "" ) return;
  last = serialized;
  lastSentAt = now;
  chrome.runtime.sendMessage({ type: "whale-meet-snapshot", snapshot }).catch(() => {});
}, SEND_INTERVAL_MS);
