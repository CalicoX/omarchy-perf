function clamp(value, min, max) {
  var n = Number(value)
  if (!isFinite(n)) n = 0
  return Math.max(min, Math.min(max, n))
}

function parseJson(raw, fallback) {
  try {
    var value = JSON.parse(String(raw || ""))
    if (value === undefined || value === null) return fallback
    return value
  } catch (e) {
    return fallback
  }
}

function emptyTop() {
  return { cpu: [], mem: [], gpu: [] }
}

function emptySnapshot() {
  return {
    cpu: { percent: 0, cores: [], freqMhz: null, tempC: null, model: "CPU", load: [0, 0, 0] },
    mem: { used: 0, total: 0, percent: 0, swapUsed: 0, swapTotal: 0, swapPercent: 0 },
    gpu: null,
    net: { iface: "", rxBps: 0, txBps: 0 },
    disk: { mount: "/", used: 0, total: 0, percent: 0 },
    top: emptyTop()
  }
}

function parseTopRow(row) {
  if (!row || typeof row !== "object") return null
  var name = String(row.name || "").trim()
  if (!name) return null
  return {
    name: name.slice(0, 18),
    rss: Math.max(0, Number(row.rss) || 0),
    percent: clamp(row.percent, 0, 100),
    memPercent: clamp(row.memPercent, 0, 100),
    gpuMiB: Math.max(0, Number(row.gpuMiB) || 0)
  }
}

function parseTop(raw) {
  var data = raw && typeof raw === "object" ? raw : {}
  function list(key) {
    var rows = Array.isArray(data[key]) ? data[key] : []
    var out = []
    for (var i = 0; i < rows.length && out.length < 4; i++) {
      var row = parseTopRow(rows[i])
      if (row) out.push(row)
    }
    return out
  }
  return { cpu: list("cpu"), mem: list("mem"), gpu: list("gpu") }
}

function parseSnapshot(raw) {
  var data = parseJson(raw, null)
  if (!data || typeof data !== "object") return emptySnapshot()
  var cpu = data.cpu && typeof data.cpu === "object" ? data.cpu : {}
  var mem = data.mem && typeof data.mem === "object" ? data.mem : {}
  var net = data.net && typeof data.net === "object" ? data.net : {}
  var disk = data.disk && typeof data.disk === "object" ? data.disk : {}
  var cores = Array.isArray(cpu.cores) ? cpu.cores.map(function(v) { return clamp(v, 0, 100) }) : []
  var gpu = null
  if (data.gpu && typeof data.gpu === "object") {
    gpu = {
      name: String(data.gpu.name || "GPU"),
      percent: clamp(data.gpu.percent, 0, 100),
      memUsedMiB: data.gpu.memUsedMiB,
      memTotalMiB: data.gpu.memTotalMiB,
      memPercent: clamp(data.gpu.memPercent, 0, 100),
      tempC: data.gpu.tempC,
      powerW: data.gpu.powerW,
      powerMaxW: data.gpu.powerMaxW,
      clockMhz: data.gpu.clockMhz,
      fan: data.gpu.fan
    }
  }
  return {
    cpu: {
      percent: clamp(cpu.percent, 0, 100),
      cores: cores,
      freqMhz: cpu.freqMhz,
      tempC: cpu.tempC,
      model: String(cpu.model || "CPU"),
      load: Array.isArray(cpu.load) ? cpu.load : [0, 0, 0]
    },
    mem: {
      used: Math.max(0, Number(mem.used) || 0),
      total: Math.max(0, Number(mem.total) || 0),
      percent: clamp(mem.percent, 0, 100),
      swapUsed: Math.max(0, Number(mem.swapUsed) || 0),
      swapTotal: Math.max(0, Number(mem.swapTotal) || 0),
      swapPercent: clamp(mem.swapPercent, 0, 100)
    },
    gpu: gpu,
    net: {
      iface: String(net.iface || ""),
      rxBps: Math.max(0, Number(net.rxBps) || 0),
      txBps: Math.max(0, Number(net.txBps) || 0)
    },
    disk: {
      mount: String(disk.mount || "/"),
      used: Math.max(0, Number(disk.used) || 0),
      total: Math.max(0, Number(disk.total) || 0),
      percent: clamp(disk.percent, 0, 100)
    },
    top: parseTop(data.top)
  }
}

function formatTopCpu(rows) {
  var list = Array.isArray(rows) ? rows : []
  if (!list.length) return "—"
  return list.map(function(row) {
    return row.name + "  " + formatPercent(row.percent)
  }).join("\n")
}

function formatTopMem(rows) {
  var list = Array.isArray(rows) ? rows : []
  if (!list.length) return "—"
  return list.map(function(row) {
    return row.name + "  " + formatBytes(row.rss)
  }).join("\n")
}

function formatTopGpu(rows) {
  var list = Array.isArray(rows) ? rows : []
  if (!list.length) return "—"
  return list.map(function(row) {
    return row.name + "  " + Math.round(row.gpuMiB) + " MiB"
  }).join("\n")
}

function formatHeavyBlock(heavy) {
  var h = heavy && Array.isArray(heavy.cpu) ? heavy : emptyTop()
  function flat(text) {
    return String(text || "—").split("\n").join(" · ")
  }
  return "CPU  " + flat(formatTopCpu(h.cpu)) + "\nMEM  " + flat(formatTopMem(h.mem)) + "\nGPU  " + flat(formatTopGpu(h.gpu))
}

function formatPercent(value) {
  return Math.round(clamp(value, 0, 100)) + "%"
}

function formatBytes(bytes) {
  var n = Number(bytes)
  if (!isFinite(n) || n < 0) n = 0
  var units = ["B", "KB", "MB", "GB", "TB"]
  var i = 0
  while (n >= 1024 && i < units.length - 1) {
    n /= 1024
    i++
  }
  var digits = n >= 10 || i === 0 ? 0 : 1
  return n.toFixed(digits) + " " + units[i]
}

function formatRate(bps) {
  return formatBytes(bps) + "/s"
}

function formatMhz(value) {
  var n = Number(value)
  if (!isFinite(n) || n <= 0) return "—"
  if (n >= 1000) return (n / 1000).toFixed(2) + " GHz"
  return Math.round(n) + " MHz"
}

function formatTemp(value) {
  var n = Number(value)
  if (!isFinite(n)) return "—"
  return Math.round(n) + "°"
}

function formatLoad(load) {
  var list = Array.isArray(load) ? load : []
  return list.slice(0, 3).map(function(v) {
    var n = Number(v)
    if (!isFinite(n)) n = 0
    return n.toFixed(2)
  }).join("  ")
}

function isHot(value) {
  return Number(value) >= 85
}

function formatBarValue(value, fallback) {
  if (value === null || value === undefined || value === "") return fallback || "--"
  var n = Math.round(clamp(value, 0, 100))
  return n < 10 ? " " + n : String(n)
}

function barCells(snapshot) {
  var data = snapshot || emptySnapshot()
  return [
    { icon: "󰘚", value: formatBarValue(data.cpu.percent), hot: isHot(data.cpu.percent) },
    { icon: "󰍛", value: formatBarValue(data.mem.percent), hot: isHot(data.mem.percent) },
    { icon: "󰢮", value: data.gpu ? formatBarValue(data.gpu.percent) : "--", hot: !!(data.gpu && isHot(data.gpu.percent)) }
  ]
}

function barLabel(snapshot, vertical) {
  var cells = barCells(snapshot)
  if (vertical) return cells.map(function(cell) { return cell.value.trim() }).join("\n")
  return cells.map(function(cell) { return cell.icon + " " + cell.value }).join("  ")
}

function tooltip(snapshot) {
  var data = snapshot || emptySnapshot()
  var parts = [
    "CPU " + formatPercent(data.cpu.percent),
    "MEM " + formatPercent(data.mem.percent)
  ]
  if (data.gpu) parts.push("GPU " + formatPercent(data.gpu.percent))
  return parts.join(" · ")
}

function pushHistory(values, next, max) {
  var list = Array.isArray(values) ? values.slice() : []
  var cap = Math.max(2, Number(max) || 40)
  list.push(clamp(next, 0, 100))
  if (list.length > cap) list = list.slice(list.length - cap)
  return list
}

function usageTone(value) {
  var n = Number(value)
  if (n >= 90) return "critical"
  if (n >= 75) return "warn"
  return "ok"
}

if (typeof module !== "undefined") {
  module.exports = {
    clamp: clamp,
    parseJson: parseJson,
    emptySnapshot: emptySnapshot,
    emptyTop: emptyTop,
    parseTop: parseTop,
    parseSnapshot: parseSnapshot,
    formatTopCpu: formatTopCpu,
    formatTopMem: formatTopMem,
    formatTopGpu: formatTopGpu,
    formatHeavyBlock: formatHeavyBlock,
    formatPercent: formatPercent,
    formatBytes: formatBytes,
    formatRate: formatRate,
    formatMhz: formatMhz,
    formatTemp: formatTemp,
    formatLoad: formatLoad,
    isHot: isHot,
    formatBarValue: formatBarValue,
    barCells: barCells,
    barLabel: barLabel,
    tooltip: tooltip,
    pushHistory: pushHistory,
    usageTone: usageTone
  }
}
