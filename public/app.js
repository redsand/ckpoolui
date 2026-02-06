const chartConfigs = [
  { key: "hashrate1m", label: "1m Hashrate" },
  { key: "hashrate5m", label: "5m Hashrate" },
  { key: "hashrate1hr", label: "1hr Hashrate" },
  { key: "hashrate1d", label: "1d Hashrate" },
  { key: "hashrate7d", label: "7d Hashrate" }
];

const elements = {
  address: document.getElementById("address"),
  totalMined: document.getElementById("total-mined"),
  lastSync: document.getElementById("last-sync"),
  status: document.getElementById("status"),
  workers: document.getElementById("workers"),
  shares: document.getElementById("shares"),
  authorised: document.getElementById("authorised"),
  dataCount: document.getElementById("data-count"),
  accountValue: document.getElementById("account-value"),
  bestshare: document.getElementById("bestshare"),
  bestever: document.getElementById("bestever"),
  lastshare: document.getElementById("lastshare"),
  winnerValue: document.getElementById("winner-value"),
  winnerUpdated: document.getElementById("winner-updated")
};

const knobCards = document.querySelectorAll(".knob-card");
const chartsRoot = document.getElementById("charts");
const charts = new Map();
let history = [];

class LineChart {
  constructor(canvas) {
    this.canvas = canvas;
    this.ctx = canvas.getContext("2d");
    this.data = [];
  }

  setData(data) {
    this.data = data;
    this.render();
  }

  render() {
    const { canvas, ctx } = this;
    const rect = canvas.getBoundingClientRect();
    const ratio = window.devicePixelRatio || 1;
    canvas.width = Math.floor(rect.width * ratio);
    canvas.height = Math.floor(rect.height * ratio);
    ctx.scale(ratio, ratio);

    ctx.clearRect(0, 0, rect.width, rect.height);
    ctx.lineWidth = 2;
    ctx.strokeStyle = "rgba(57,255,113,0.9)";

    drawGrid(ctx, rect.width, rect.height);

    if (this.data.length < 2) {
      return;
    }

    const xs = this.data.map((point) => point.x);
    const ys = this.data.map((point) => point.y).filter((value) => Number.isFinite(value));
    if (!ys.length) {
      return;
    }

    const minX = Math.min(...xs);
    const maxX = Math.max(...xs);
    const minY = Math.min(...ys);
    const maxY = Math.max(...ys);
    const padding = 8;

    ctx.beginPath();
    this.data.forEach((point, index) => {
      const x = lerp(padding, rect.width - padding, (point.x - minX) / (maxX - minX || 1));
      const y =
        rect.height -
        lerp(padding, rect.height - padding, (point.y - minY) / (maxY - minY || 1));
      if (index === 0) {
        ctx.moveTo(x, y);
      } else {
        ctx.lineTo(x, y);
      }
    });
    ctx.stroke();

    const gradient = ctx.createLinearGradient(0, 0, 0, rect.height);
    gradient.addColorStop(0, "rgba(57,255,113,0.25)");
    gradient.addColorStop(1, "rgba(57,255,113,0.02)");
    ctx.lineTo(rect.width - padding, rect.height - padding);
    ctx.lineTo(padding, rect.height - padding);
    ctx.closePath();
    ctx.fillStyle = gradient;
    ctx.fill();
  }
}

function drawGrid(ctx, width, height) {
  ctx.save();
  ctx.strokeStyle = "rgba(79,246,255,0.08)";
  ctx.lineWidth = 1;
  const steps = 5;
  for (let i = 1; i < steps; i += 1) {
    const y = (height / steps) * i;
    ctx.beginPath();
    ctx.moveTo(0, y);
    ctx.lineTo(width, y);
    ctx.stroke();
  }
  ctx.restore();
}

function lerp(min, max, t) {
  return min + (max - min) * t;
}

function parseRate(value) {
  if (!value || typeof value !== "string") {
    return null;
  }
  const match = value.trim().match(/^([\d.]+)\s*([KMGTP])?$/i);
  if (!match) {
    return null;
  }
  const amount = Number(match[1]);
  const unit = (match[2] || "").toUpperCase();
  const multipliers = {
    "": 1,
    K: 1e3,
    M: 1e6,
    G: 1e9,
    T: 1e12,
    P: 1e15
  };
  return amount * (multipliers[unit] || 1);
}

function formatRate(value) {
  if (!Number.isFinite(value)) {
    return "--";
  }
  const units = ["H", "K", "M", "G", "T", "P"];
  let unitIndex = 0;
  let amount = value;
  while (amount >= 1000 && unitIndex < units.length - 1) {
    amount /= 1000;
    unitIndex += 1;
  }
  return `${amount.toFixed(amount >= 100 ? 0 : 1)}${units[unitIndex]}`;
}

function formatCount(value) {
  if (!Number.isFinite(value)) {
    return "--";
  }
  return value.toLocaleString();
}

function formatCryptoAmount(value, symbol) {
  if (value === null || value === undefined || value === "") {
    return `--${symbol ? ` ${symbol}` : ""}`;
  }
  const amount = Number(value);
  if (!Number.isFinite(amount)) {
    return `${value}${symbol ? ` ${symbol}` : ""}`;
  }
  const decimals = amount >= 1 ? 4 : 8;
  return `${amount.toFixed(decimals)}${symbol ? ` ${symbol}` : ""}`;
}

function formatTimestamp(epoch) {
  if (!epoch) {
    return "--";
  }
  const date = new Date(epoch * 1000);
  return date.toLocaleTimeString();
}

function maskAddress(address) {
  if (!address || address.length <= 12) {
    return address || "--";
  }
  return `${address.slice(0, 6)}...${address.slice(-6)}`;
}

function timeAgo(epochSeconds) {
  if (!epochSeconds) {
    return "--";
  }
  const delta = Math.max(0, Date.now() - epochSeconds * 1000);
  const minutes = Math.floor(delta / 60000);
  if (minutes < 1) {
    return "just now";
  }
  if (minutes < 60) {
    return `${minutes}m ago`;
  }
  const hours = Math.floor(minutes / 60);
  return `${hours}h ago`;
}

function setKnobProgress(card, percent) {
  const ring = card.querySelector(".progress");
  const circumference = 289;
  const offset = circumference - circumference * Math.min(1, Math.max(0, percent));
  ring.style.strokeDashoffset = offset.toFixed(2);
}

function updateKnobs(latest) {
  const bestshare = Number(latest?.bestshare);
  const bestever = Number(latest?.bestever);
  const lastshare = Number(latest?.lastshare);

  elements.bestshare.textContent = formatCount(bestshare);
  elements.bestever.textContent = formatCount(bestever);
  elements.lastshare.textContent = timeAgo(lastshare);

  const bestshareMax = Math.max(...history.map((entry) => Number(entry.bestshare) || 0), 1);
  const besteverMax = Math.max(...history.map((entry) => Number(entry.bestever) || 0), 1);
  const lastshareAge = lastshare ? (Date.now() - lastshare * 1000) / 60000 : 0;

  knobCards.forEach((card) => {
    const key = card.dataset.key;
    if (key === "bestshare") {
      setKnobProgress(card, bestshare / bestshareMax);
    }
    if (key === "bestever") {
      setKnobProgress(card, bestever / besteverMax);
    }
    if (key === "lastshare") {
      setKnobProgress(card, Math.min(1, lastshareAge / 60));
    }
  });
}

function updateStats(latest) {
  elements.workers.textContent = formatCount(latest?.workers);
  elements.shares.textContent = formatCount(latest?.shares);
  elements.authorised.textContent = formatTimestamp(latest?.authorised);
  elements.dataCount.textContent = formatCount(history.length);
  if (latest?.collectedAt) {
    elements.lastSync.textContent = new Date(latest.collectedAt).toLocaleTimeString();
  }
}

function updateWinner(latest) {
  const bestever = Number(latest?.bestever);
  elements.winnerValue.textContent = formatCount(bestever);
  elements.winnerUpdated.textContent = latest?.lastshare
    ? `Last share ${timeAgo(latest.lastshare)}`
    : "--";
}

function buildCharts() {
  chartsRoot.innerHTML = "";
  chartConfigs.forEach((config) => {
    const card = document.createElement("div");
    card.className = "chart-card";

    const header = document.createElement("div");
    header.className = "chart-title";
    const label = document.createElement("span");
    label.textContent = config.label;
    const value = document.createElement("div");
    value.className = "chart-value";
    value.textContent = "--";
    header.append(label, value);

    const canvas = document.createElement("canvas");
    card.append(header, canvas);
    chartsRoot.append(card);
    charts.set(config.key, { chart: new LineChart(canvas), value });
  });
}

function updateCharts() {
  chartConfigs.forEach((config) => {
    const chartInfo = charts.get(config.key);
    if (!chartInfo) {
      return;
    }
    const data = history
      .map((entry) => ({
        x: entry.collectedAt,
        y: parseRate(entry[config.key])
      }))
      .filter((point) => Number.isFinite(point.y));
    chartInfo.chart.setData(data);
    const latest = history[history.length - 1];
    chartInfo.value.textContent = latest ? latest[config.key] || "--" : "--";
  });
}

async function loadMetrics() {
  const res = await fetch("/api/metrics");
  const payload = await res.json();
  history = payload.history || [];
  elements.address.textContent = maskAddress(payload.address);
  elements.totalMined.textContent = formatCryptoAmount(payload.totalMined, payload.coinSymbol);
  elements.accountValue.textContent = formatCryptoAmount(payload.accountValue, payload.coinSymbol);
  elements.status.textContent = payload.lastError ? `Error: ${payload.lastError}` : "Live";
  updateStats(history[history.length - 1]);
  updateKnobs(history[history.length - 1]);
  updateWinner(history[history.length - 1]);
  updateCharts();
}

async function pollLatest() {
  const res = await fetch("/api/latest");
  const payload = await res.json();
  if (payload.latest && (!history.length || payload.latest.collectedAt > history[history.length - 1].collectedAt)) {
    history.push(payload.latest);
  }
  elements.totalMined.textContent = formatCryptoAmount(payload.totalMined, payload.coinSymbol);
  elements.accountValue.textContent = formatCryptoAmount(payload.accountValue, payload.coinSymbol);
  elements.status.textContent = payload.lastError ? `Error: ${payload.lastError}` : "Live";
  updateStats(payload.latest);
  updateKnobs(payload.latest);
  updateWinner(payload.latest);
  updateCharts();
}

function schedule() {
  setInterval(() => {
    pollLatest().catch(() => {});
  }, 10000);
}

function init() {
  buildCharts();
  loadMetrics().catch(() => {});
  schedule();
  window.addEventListener("resize", () => {
    updateCharts();
  });
}

init();
