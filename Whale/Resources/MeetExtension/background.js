// Forwards call snapshots from Meet tabs to the Whale app. The released app listens on
// 47821 and the Dev build on 47822; whichever is running answers.
const PORTS = [47821, 47822];

chrome.runtime.onMessage.addListener((message) => {
  if (message?.type !== "whale-meet-snapshot") return;
  const body = JSON.stringify(message.snapshot);
  for (const port of PORTS) {
    fetch(`http://127.0.0.1:${port}/meet`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body,
    }).catch(() => {});
  }
});
