// Every page tells the test what was done on it, and when it is opened, looked at and closed.
const me = Math.random().toString(36).slice(2), here = location.pathname.slice(1) + location.search;
function did(what, data = {}) { navigator.sendBeacon("/did", JSON.stringify({ page: here, id: me, what, ...data })); }
did("open", { visible: document.visibilityState === "visible" });
addEventListener("pagehide", () => did("closed"));
document.addEventListener("visibilitychange", () => did(document.visibilityState === "visible" ? "shown" : "hidden"));
