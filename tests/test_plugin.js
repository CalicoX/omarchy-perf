#!/usr/bin/env node
const assert = require("assert")
const fs = require("fs")
const path = require("path")

const pluginDir = path.resolve(__dirname, "..")
const home = process.env.HOME

const manifest = JSON.parse(fs.readFileSync(path.join(pluginDir, "manifest.json"), "utf8"))
assert.strictEqual(manifest.id, "stillpilot.perf")
assert.ok(manifest.kinds.indexOf("bar-widget") !== -1)
assert.strictEqual(manifest.entryPoints.barWidget, "Panel.qml")
assert.ok(fs.existsSync(path.join(pluginDir, "Panel.qml")))
assert.ok(fs.existsSync(path.join(pluginDir, "Model.js")))
assert.ok(fs.existsSync(path.join(pluginDir, "collect.py")))
assert.ok(fs.existsSync(path.join(pluginDir, "MeterBar.qml")))
assert.ok(fs.existsSync(path.join(pluginDir, "Sparkline.qml")))
assert.ok(fs.existsSync(path.join(pluginDir, "RingGauge.qml")))
assert.ok(fs.existsSync(path.join(pluginDir, "ProcessRow.qml")))
assert.ok(fs.existsSync(path.join(pluginDir, "README.md")))
assert.ok(fs.existsSync(path.join(pluginDir, "LICENSE")))

const panel = fs.readFileSync(path.join(pluginDir, "Panel.qml"), "utf8")
assert.ok(panel.indexOf("stillpilot.perf") !== -1)
assert.ok(panel.indexOf("KeyboardPanel") !== -1)
assert.ok(panel.indexOf("collect.py") !== -1)
assert.ok(panel.indexOf("RingGauge") !== -1)
assert.ok(panel.indexOf("ProcessRow") !== -1)
assert.ok(panel.indexOf("TOP PROCESSES") !== -1)
assert.ok(panel.indexOf("PRESSURE") !== -1)
assert.ok(panel.indexOf("MEMORY") !== -1)
assert.ok(panel.indexOf("root.apps") !== -1)
assert.ok(panel.indexOf("MeterBar") !== -1)
assert.ok(panel.indexOf("Sparkline") !== -1)
assert.ok(panel.indexOf("label: \"CPU\"") !== -1)
assert.ok(panel.indexOf("label: \"MEM\"") !== -1)
assert.ok(panel.indexOf("label: \"GPU\"") !== -1)
assert.ok(panel.indexOf("Disk /") !== -1)
assert.ok(/\bproperty\s+var\s+top\b/.test(panel) === false)
assert.ok(panel.indexOf("required property") === -1 || panel.indexOf("required property var modelData") !== -1)

const collector = fs.readFileSync(path.join(pluginDir, "collect.py"), "utf8")
assert.ok(collector.indexOf("nvidia-smi") !== -1)
assert.ok(collector.indexOf("/proc/stat") !== -1)
assert.ok(collector.indexOf("/proc/meminfo") !== -1)
assert.ok(collector.indexOf("collect_apps") !== -1)
assert.ok(collector.indexOf("query-compute-apps") !== -1)

const shellPath = path.join(home, ".config/omarchy/shell.json")
if (fs.existsSync(shellPath)) {
  const shell = JSON.parse(fs.readFileSync(shellPath, "utf8"))
  const disabled = shell.disabledPlugins || []
  assert.ok(disabled.indexOf("stillpilot.perf") === -1)
}

console.log("ok")
