const http = require("http");
const https = require("https");
const fs = require("fs");
const path = require("path");
const url = require("url");

const ROOT = __dirname;
const PUBLIC_DIR = path.join(ROOT, "public");
const DATA_DIR = path.join(ROOT, "data");
const DATA_FILE = path.join(DATA_DIR, "metrics.jsonl");
const CONFIG_FILE = path.join(ROOT, "config.json");
const MAX_AGE_MS = 30 * 24 * 60 * 60 * 1000;

if (!fs.existsSync(DATA_DIR)) {
  fs.mkdirSync(DATA_DIR, { recursive: true });
}

let config = { address: "", intervalSeconds: 60 };
try {
  config = JSON.parse(fs.readFileSync(CONFIG_FILE, "utf8"));
} catch (err) {
  console.error("Failed to read config.json:", err.message);
}

const address = config.address || "";
const intervalSeconds = Math.max(5, Number(config.intervalSeconds) || 60);
const coinSymbol = typeof config.coinSymbol === "string" && config.coinSymbol.trim()
  ? config.coinSymbol.trim()
  : "BTC";
const insecureSkipVerify = Boolean(config.insecureSkipVerify);
const apiUrl = address ? `https://www.ckpool.org/users/${address}` : "";

if (insecureSkipVerify) {
  process.env.NODE_TLS_REJECT_UNAUTHORIZED = "0";
}

let history = loadHistory();
let fetchCount = 0;
let lastError = null;

function extractTotalMined(entry) {
  if (!entry) {
    return null;
  }
  const candidates = ["totalMined", "total", "paid", "payout", "reward", "balance"];
  for (const key of candidates) {
    if (entry[key] !== undefined && entry[key] !== null) {
      return entry[key];
    }
  }
  return null;
}

function extractAccountValue(entry) {
  if (!entry) {
    return null;
  }
  const candidates = ["balance", "total", "totalMined", "payout", "reward", "paid"];
  for (const key of candidates) {
    if (entry[key] !== undefined && entry[key] !== null) {
      return entry[key];
    }
  }
  return null;
}

function loadHistory() {
  if (!fs.existsSync(DATA_FILE)) {
    return [];
  }
  const text = fs.readFileSync(DATA_FILE, "utf8").trim();
  if (!text) {
    return [];
  }
  const entries = text
    .split(/\r?\n/)
    .map((line) => {
      try {
        return JSON.parse(line);
      } catch {
        return null;
      }
    })
    .filter(Boolean);
  return prune(entries);
}

function prune(entries) {
  const cutoff = Date.now() - MAX_AGE_MS;
  return entries.filter((entry) => entry.collectedAt >= cutoff);
}

function appendEntry(entry) {
  fs.appendFileSync(DATA_FILE, `${JSON.stringify(entry)}\n`);
}

function rewriteHistory() {
  const payload = history.length
    ? `${history.map((entry) => JSON.stringify(entry)).join("\n")}\n`
    : "";
  fs.writeFileSync(DATA_FILE, payload);
}

async function poll() {
  if (!apiUrl) {
    lastError = "Missing address in config.json";
    return;
  }

  try {
    const data = await fetchJson(apiUrl);
    const entry = { collectedAt: Date.now(), ...data };
    history.push(entry);
    history = prune(history);
    fetchCount += 1;

    if (fetchCount % 20 === 0) {
      rewriteHistory();
    } else {
      appendEntry(entry);
    }
    lastError = null;
  } catch (err) {
    lastError = err.message;
  }
}

function fetchJson(target) {
  return fetchJsonHttps(target).catch((err) => {
    if (typeof fetch !== "function") {
      throw err;
    }
    return fetch(target, { headers: { "User-Agent": "ckpool-ui" } }).then((res) => {
      if (!res.ok) {
        throw new Error(`HTTP ${res.status}`);
      }
      return res.json();
    });
  });
}

function fetchJsonHttps(target) {
  return new Promise((resolve, reject) => {
    const agent = insecureSkipVerify
      ? new https.Agent({ rejectUnauthorized: false })
      : undefined;
    const req = https.get(
      target,
      { headers: { "User-Agent": "ckpool-ui" }, agent },
      (res) => {
        let data = "";
        res.on("data", (chunk) => {
          data += chunk;
        });
        res.on("end", () => {
          if (res.statusCode < 200 || res.statusCode >= 300) {
            reject(new Error(`HTTP ${res.statusCode}`));
            return;
          }
          try {
            resolve(JSON.parse(data));
          } catch (err) {
            reject(err);
          }
        });
      }
    );
    req.on("error", reject);
  });
}

function sendJson(res, status, payload) {
  const body = JSON.stringify(payload);
  res.writeHead(status, {
    "Content-Type": "application/json",
    "Content-Length": Buffer.byteLength(body),
    "Cache-Control": "no-store"
  });
  res.end(body);
}

function sendText(res, status, body) {
  res.writeHead(status, {
    "Content-Type": "text/plain; charset=utf-8",
    "Content-Length": Buffer.byteLength(body)
  });
  res.end(body);
}

function contentTypeFor(filePath) {
  const ext = path.extname(filePath).toLowerCase();
  switch (ext) {
    case ".html":
      return "text/html; charset=utf-8";
    case ".css":
      return "text/css; charset=utf-8";
    case ".js":
      return "text/javascript; charset=utf-8";
    case ".json":
      return "application/json";
    case ".svg":
      return "image/svg+xml";
    default:
      return "application/octet-stream";
  }
}

function serveStatic(req, res, pathname) {
  const safePath = path.normalize(path.join(PUBLIC_DIR, pathname));
  if (!safePath.startsWith(PUBLIC_DIR)) {
    sendText(res, 403, "Forbidden");
    return;
  }
  const target = pathname === "/" ? path.join(PUBLIC_DIR, "index.html") : safePath;
  if (!fs.existsSync(target) || fs.statSync(target).isDirectory()) {
    sendText(res, 404, "Not found");
    return;
  }
  const body = fs.readFileSync(target);
  res.writeHead(200, {
    "Content-Type": contentTypeFor(target),
    "Content-Length": body.length
  });
  res.end(body);
}

const server = http.createServer((req, res) => {
  const parsed = url.parse(req.url, true);
  if (parsed.pathname.startsWith("/api")) {
    if (parsed.pathname === "/api/metrics") {
      const since = Number(parsed.query.since) || 0;
      const items = since
        ? history.filter((entry) => entry.collectedAt > since)
        : history;
      sendJson(res, 200, {
        address,
        coinSymbol,
        intervalSeconds,
        totalMined: extractTotalMined(history[history.length - 1]),
        accountValue: extractAccountValue(history[history.length - 1]),
        count: items.length,
        history: items,
        lastError
      });
      return;
    }
    if (parsed.pathname === "/api/latest") {
      const latest = history[history.length - 1] || null;
      sendJson(res, 200, {
        address,
        coinSymbol,
        intervalSeconds,
        totalMined: extractTotalMined(latest),
        accountValue: extractAccountValue(latest),
        latest,
        lastError
      });
      return;
    }
    if (parsed.pathname === "/api/config") {
      sendJson(res, 200, {
        address,
        coinSymbol,
        intervalSeconds,
        lastError
      });
      return;
    }
    if (parsed.pathname === "/api/health") {
      sendJson(res, 200, { ok: true });
      return;
    }
    sendJson(res, 404, { error: "Unknown endpoint" });
    return;
  }

  serveStatic(req, res, parsed.pathname || "/");
});

const port = Number(process.env.PORT) || 3000;
server.listen(port, () => {
  console.log(`CKPool UI running on http://localhost:${port}`);
});

poll();
setInterval(poll, intervalSeconds * 1000);
