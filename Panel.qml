import QtQuick
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons
import "Model.js" as Model

Panel {
  id: root
  moduleName: "stillpilot.perf"
  ipcTarget: "stillpilot.perf"

  property var snapshot: Model.emptySnapshot()
  property var cpuHistory: []
  property var memHistory: []
  property var gpuHistory: []
  readonly property string pluginDir: String(Qt.resolvedUrl(".")).replace(/^file:\/\//, "").replace(/\/$/, "")
  readonly property var cpu: snapshot.cpu
  readonly property var mem: snapshot.mem
  readonly property var gpu: snapshot.gpu
  readonly property var net: snapshot.net
  readonly property var disk: snapshot.disk
  readonly property var heavy: snapshot.top && snapshot.top.cpu ? snapshot.top : { cpu: [], mem: [], gpu: [], apps: [] }
  readonly property var apps: {
    var data = root.heavy
    if (data && Array.isArray(data.apps)) return data.apps
    return []
  }
  readonly property var pressureArcs: Model.pressureSegments(root.mem.pressure)
  readonly property var memoryArcs: Model.memSegments(root.mem)
  readonly property color fg: bar ? bar.foreground : Color.foreground
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property var cells: Model.barCells(root.snapshot)
  readonly property var appLibrary: bar && bar.shell ? bar.shell.appLibrary : null

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  function refresh() {
    if (statsProc.running) return
    statsProc.running = true
  }

  function applySnapshot(raw) {
    var next = Model.parseSnapshot(raw)
    root.snapshot = next
    root.cpuHistory = Model.pushHistory(root.cpuHistory, next.cpu.percent, 40)
    root.memHistory = Model.pushHistory(root.memHistory, next.mem.percent, 40)
    if (next.gpu)
      root.gpuHistory = Model.pushHistory(root.gpuHistory, next.gpu.percent, 40)
  }

  onOpenedChanged: if (opened) refresh()

  Process {
    id: statsProc
    command: ["python3", root.pluginDir + "/collect.py"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applySnapshot(text)
    }
  }

  Timer {
    interval: root.opened ? 1000 : 2000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "CPU " + Model.formatBarValue(root.cpu.percent).trim() + "  MEM " + Model.formatBarValue(root.mem.percent).trim() + "  GPU " + (root.gpu ? Model.formatBarValue(root.gpu.percent).trim() : "--")
    hasVisualContent: true
    fontSize: Style.bar.iconFont
    horizontalMargin: 8.75
    tooltipText: Model.tooltip(root.snapshot)
    active: Model.isHot(root.cpu.percent) || Model.isHot(root.mem.percent) || (root.gpu ? Model.isHot(root.gpu.percent) : false)
    onPressed: function(b) { root.toggle() }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened === true
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(440))
    contentHeight: panel.fittedContentHeight(column.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(14)

        Row {
          width: parent.width
          spacing: Style.space(14)

          Text {
            text: "󰓅"
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.display
            anchors.verticalCenter: parent.verticalCenter
          }

          Column {
            width: parent.width - parent.spacing - Style.space(36)
            spacing: Style.space(2)

            Text {
              text: "Performance"
              color: root.fg
              font.family: root.fontFamily
              font.pixelSize: Style.font.title
              font.bold: true
              elide: Text.ElideRight
              width: parent.width
            }

            Text {
              text: root.cpu.model
              color: Qt.darker(root.fg, 1.4)
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              elide: Text.ElideRight
              width: parent.width
            }
          }
        }

        Item {
          width: parent.width
          height: pressureRing.height

          Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Style.space(24)

            RingGauge {
              id: pressureRing
              value: root.mem.pressure
              caption: "PRESSURE"
              segments: root.pressureArcs
              foreground: root.fg
              fontFamily: root.fontFamily
              ringSize: Style.space(128)
            }

            RingGauge {
              id: memoryRing
              value: root.mem.percent
              caption: "MEMORY"
              segments: root.memoryArcs
              foreground: root.fg
              fontFamily: root.fontFamily
              ringSize: Style.space(128)
            }
          }
        }

        PanelSectionHeader {
          text: "TOP PROCESSES"
          foreground: root.fg
          fontFamily: root.fontFamily
        }

        Column {
          width: parent.width
          spacing: Style.space(2)

          Repeater {
            model: root.apps

            ProcessRow {
              required property var modelData
              width: column.width
              app: modelData
              foreground: root.fg
              fontFamily: root.fontFamily
              appLibrary: root.appLibrary
            }
          }
        }

        Text {
          visible: root.apps.length === 0
          width: parent.width
          text: "No heavy processes"
          color: Qt.darker(root.fg, 1.4)
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }

        PanelSeparator { foreground: root.fg }

        MeterBar {
          label: "CPU"
          detail: Model.formatPercent(root.cpu.percent) + "  " + Model.formatMhz(root.cpu.freqMhz) + "  " + Model.formatTemp(root.cpu.tempC)
          value: root.cpu.percent
          foreground: root.fg
          fontFamily: root.fontFamily
          hot: Model.isHot(root.cpu.percent)
        }

        Sparkline {
          width: parent.width
          values: root.cpuHistory
          foreground: root.fg
          hot: Model.isHot(root.cpu.percent)
        }

        Row {
          width: parent.width
          spacing: 2

          Repeater {
            model: root.cpu.cores

            Rectangle {
              required property var modelData
              width: Math.max(2, (column.width - Math.max(0, (root.cpu.cores.length - 1) * 2)) / Math.max(1, root.cpu.cores.length))
              height: Style.space(18)
              radius: 1
              color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.12)

              Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Math.max(2, parent.height * Math.max(0, Math.min(1, Number(modelData) / 100)))
                radius: 1
                color: Number(modelData) >= 85 ? Color.urgent : root.fg
              }
            }
          }
        }

        Text {
          text: "Load  " + Model.formatLoad(root.cpu.load)
          color: Qt.darker(root.fg, 1.4)
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }

        PanelSeparator { foreground: root.fg }

        MeterBar {
          label: "MEM"
          detail: Model.formatBytes(root.mem.used) + " / " + Model.formatBytes(root.mem.total)
          value: root.mem.percent
          foreground: root.fg
          fontFamily: root.fontFamily
          hot: Model.isHot(root.mem.percent)
        }

        Sparkline {
          width: parent.width
          values: root.memHistory
          foreground: root.fg
          hot: Model.isHot(root.mem.percent)
        }

        Text {
          visible: root.mem.swapTotal > 0
          text: "Swap  " + Model.formatBytes(root.mem.swapUsed) + " / " + Model.formatBytes(root.mem.swapTotal)
          color: Qt.darker(root.fg, 1.4)
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }

        PanelSeparator { foreground: root.fg; visible: root.gpu ? true : false }

        Column {
          visible: root.gpu ? true : false
          width: parent.width
          spacing: Style.space(10)

          MeterBar {
            label: "GPU"
            detail: root.gpu ? (Model.formatPercent(root.gpu.percent) + "  " + Model.formatTemp(root.gpu.tempC) + "  " + (root.gpu.powerW != null ? Math.round(root.gpu.powerW) + " W" : "")) : ""
            value: root.gpu ? root.gpu.percent : 0
            foreground: root.fg
            fontFamily: root.fontFamily
            hot: root.gpu ? Model.isHot(root.gpu.percent) : false
          }

          Sparkline {
            width: parent.width
            values: root.gpuHistory
            foreground: root.fg
            hot: root.gpu ? Model.isHot(root.gpu.percent) : false
          }

          MeterBar {
            visible: !!(root.gpu && root.gpu.memTotalMiB)
            label: "VRAM"
            detail: root.gpu ? (root.gpu.memUsedMiB + " / " + root.gpu.memTotalMiB + " MiB") : ""
            value: root.gpu ? root.gpu.memPercent : 0
            foreground: root.fg
            fontFamily: root.fontFamily
            hot: root.gpu ? Model.isHot(root.gpu.memPercent) : false
          }

          Text {
            text: root.gpu ? root.gpu.name : ""
            color: Qt.darker(root.fg, 1.4)
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            elide: Text.ElideRight
            width: parent.width
          }
        }

        PanelSeparator { foreground: root.fg }

        Row {
          width: parent.width
          spacing: Style.space(20)

          Column {
            width: (parent.width - parent.spacing) / 2
            spacing: Style.spacing.labelGap
            InfoPair { label: "Disk /"; value: Model.formatPercent(root.disk.percent) + "  " + Model.formatBytes(root.disk.used) }
            InfoPair { label: "Free"; value: Model.formatBytes(Math.max(0, root.disk.total - root.disk.used)) }
          }

          Column {
            width: (parent.width - parent.spacing) / 2
            spacing: Style.spacing.labelGap
            InfoPair { label: root.net.iface ? root.net.iface : "Net"; value: "↓ " + Model.formatRate(root.net.rxBps) }
            InfoPair { label: "Send"; value: "↑ " + Model.formatRate(root.net.txBps) }
          }
        }
      }
    }
  }

  component InfoPair: Row {
    property string label: ""
    property string value: ""
    width: parent ? parent.width : implicitWidth
    spacing: Style.space(8)

    Text {
      text: label
      color: Qt.darker(root.fg, 1.4)
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      font.bold: true
    }

    Text {
      text: value
      color: root.fg
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      elide: Text.ElideRight
      width: Math.max(0, parent.width - parent.spacing - parent.children[0].implicitWidth)
      horizontalAlignment: Text.AlignRight
    }
  }
}
