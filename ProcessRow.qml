import QtQuick
import Quickshell
import qs.Commons
import "Model.js" as Model

Item {
  id: root

  property var app: ({})
  property color foreground: Color.foreground
  property string fontFamily: Style.font.family
  property var appLibrary: null

  readonly property string appName: String(app && app.name ? app.name : "")
  readonly property int appCount: Math.max(1, Math.round(Number(app && app.count ? app.count : 1)))
  readonly property string iconId: String(app && app.icon ? app.icon : appName)
  readonly property int iconSize: Style.space(22)
  readonly property int cpuWidth: Style.space(58)
  readonly property int memWidth: Style.space(64)

  width: parent ? parent.width : implicitWidth
  height: Style.space(28)
  implicitHeight: height

  function desktopEntryFor(id) {
    var key = String(id || "")
    if (!key) return null
    var entry = DesktopEntries.heuristicLookup(key)
    if (entry) return entry
    var lower = key.toLowerCase()
    if (lower.indexOf("chrome") >= 0)
      return DesktopEntries.heuristicLookup("google-chrome") || DesktopEntries.heuristicLookup("chromium")
    var parts = key.split(".")
    var last = parts.length > 0 ? parts[parts.length - 1] : ""
    if (last && last !== key) return DesktopEntries.heuristicLookup(last)
    return null
  }

  function iconSourceFor(id) {
    var entry = desktopEntryFor(id)
    var icon = entry && entry.icon ? String(entry.icon) : String(id || "")
    if (!icon) icon = "application-x-executable"
    if (icon.indexOf("file:") === 0 || icon.indexOf("image:") === 0) return icon
    if (icon.charAt(0) === "/") return "file://" + icon
    icon = icon.replace(/\.(png|svg|xpm)$/i, "")
    var themed = Quickshell.iconPath(icon, true)
    if (themed && themed.length > 0) return themed
    if (root.appLibrary && typeof root.appLibrary.iconSource === "function") {
      var fallback = root.appLibrary.iconSource(icon)
      if (fallback) return fallback
    }
    return Quickshell.iconPath("application-x-executable", true)
  }

  Row {
    anchors.fill: parent
    spacing: Style.space(10)

    Item {
      width: root.iconSize
      height: root.iconSize
      anchors.verticalCenter: parent.verticalCenter

      Image {
        id: iconImage
        anchors.fill: parent
        source: root.iconSourceFor(root.iconId)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
        sourceSize.width: root.iconSize * 2
        sourceSize.height: root.iconSize * 2
        visible: status === Image.Ready
      }

      Text {
        anchors.centerIn: parent
        visible: iconImage.status !== Image.Ready
        text: (root.appName || "?").charAt(0).toUpperCase()
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
      }
    }

    Row {
      width: Math.max(0, parent.width - parent.spacing * 3 - root.iconSize - root.cpuWidth - root.memWidth)
      height: parent.height
      spacing: Style.space(4)
      clip: true

      Text {
        text: root.appName
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
        elide: Text.ElideRight
        width: Math.min(implicitWidth, Math.max(0, parent.width - parent.spacing - countLabel.implicitWidth))
        anchors.verticalCenter: parent.verticalCenter
      }

      Text {
        id: countLabel
        text: "· " + root.appCount
        color: Qt.darker(root.foreground, 1.45)
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    Text {
      width: root.cpuWidth
      text: Model.formatCpuPercent(root.app ? root.app.percent : 0)
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.body
      horizontalAlignment: Text.AlignRight
      anchors.verticalCenter: parent.verticalCenter
    }

    Text {
      width: root.memWidth
      text: Model.formatBytes(root.app ? root.app.rss : 0)
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.body
      horizontalAlignment: Text.AlignRight
      anchors.verticalCenter: parent.verticalCenter
    }
  }
}
