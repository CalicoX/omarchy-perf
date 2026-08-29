import QtQuick
import qs.Commons

Item {
  id: root

  property real value: 0
  property string caption: ""
  property var segments: []
  property color foreground: Color.foreground
  property string fontFamily: Style.font.family
  property int ringSize: Style.space(148)
  property int strokeWidth: Style.space(12)

  width: ringSize
  height: ringSize
  implicitWidth: ringSize
  implicitHeight: ringSize

  function cssColor(c) {
    if (c === undefined || c === null) return "rgba(255,255,255,0.12)"
    if (typeof c === "string") return c
    var a = (c.a === undefined || c.a === null) ? 1 : c.a
    return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + a + ")"
  }

  function paintRing() {
    canvas.requestPaint()
  }

  onValueChanged: paintRing()
  onSegmentsChanged: paintRing()
  onForegroundChanged: paintRing()
  onStrokeWidthChanged: paintRing()
  onWidthChanged: paintRing()
  onHeightChanged: paintRing()

  Canvas {
    id: canvas
    anchors.fill: parent
    antialiasing: true

    onPaint: {
      var ctx = getContext("2d")
      var w = width
      var h = height
      if (w < 4 || h < 4) return
      ctx.clearRect(0, 0, w, h)

      var cx = w / 2
      var cy = h / 2
      var line = Math.max(4, root.strokeWidth)
      var radius = Math.max(8, Math.min(w, h) / 2 - line / 2)
      var track = root.foreground
      var trackCss = "rgba(" + Math.round(track.r * 255) + "," + Math.round(track.g * 255) + "," + Math.round(track.b * 255) + ",0.12)"

      ctx.lineCap = "butt"
      ctx.lineWidth = line
      ctx.strokeStyle = trackCss
      ctx.beginPath()
      ctx.arc(cx, cy, radius, 0, Math.PI * 2, false)
      ctx.stroke()

      var list = root.segments
      if (!list || !list.length) return

      var cursor = 0
      var gap = 0.014
      for (var i = 0; i < list.length; i++) {
        var seg = list[i]
        if (!seg) continue
        var span = Number(seg.fraction)
        if (!isFinite(span) || span <= 0.002) continue
        span = Math.min(span, Math.max(0, 1 - cursor))
        if (span <= 0.002) break
        var start = cursor
        var end = cursor + span
        cursor = end
        var pad = span > gap * 2.5 ? gap / 2 : 0
        var a0 = -Math.PI / 2 + (start + pad) * Math.PI * 2
        var a1 = -Math.PI / 2 + (end - pad) * Math.PI * 2
        if (a1 <= a0) continue
        ctx.strokeStyle = root.cssColor(seg.color)
        ctx.beginPath()
        ctx.arc(cx, cy, radius, a0, a1, false)
        ctx.stroke()
      }
    }
  }

  Column {
    anchors.centerIn: parent
    spacing: Style.space(2)

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: Math.round(Math.max(0, Math.min(100, Number(root.value) || 0))) + "%"
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.display
      font.bold: true
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: root.caption
      color: Qt.darker(root.foreground, 1.45)
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      font.bold: true
      font.letterSpacing: 1.2
    }
  }
}
