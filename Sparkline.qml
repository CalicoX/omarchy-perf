import QtQuick
import qs.Commons

Item {
  id: root

  property var values: []
  property color foreground: Color.foreground
  property bool hot: false

  implicitHeight: Style.space(28)

  readonly property color fillColor: root.hot ? Color.urgent : root.foreground
  readonly property int count: Math.max(1, Array.isArray(root.values) ? root.values.length : 0)

  Row {
    anchors.fill: parent
    spacing: 1

    Repeater {
      model: root.count

      Rectangle {
        required property int index
        width: Math.max(1, (root.width - Math.max(0, root.count - 1)) / root.count)
        height: {
          var list = root.values
          var n = list && list.length ? Number(list[index]) : 0
          if (!isFinite(n)) n = 0
          return Math.max(2, root.height * Math.max(0, Math.min(1, n / 100)))
        }
        anchors.bottom: parent.bottom
        radius: 1
        color: root.fillColor
        opacity: 0.4 + 0.6 * (index / Math.max(1, root.count - 1))
      }
    }
  }
}
