import QtQuick
import qs.Commons

Item {
  id: root

  property real value: 0
  property string label: ""
  property string detail: ""
  property color foreground: Color.foreground
  property string fontFamily: Style.font.family
  property bool hot: false

  width: parent ? parent.width : implicitWidth
  implicitHeight: labelRow.implicitHeight + Style.space(8)

  readonly property color fillColor: root.hot ? Color.urgent : root.foreground

  Row {
    id: labelRow
    width: parent.width
    spacing: Style.space(10)

    Text {
      text: root.label
      color: Qt.darker(root.foreground, 1.4)
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      font.bold: true
      width: Math.max(Style.space(56), implicitWidth)
    }

    Text {
      text: root.detail
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.body
      elide: Text.ElideRight
      width: parent.width - parent.spacing - (parent.children[0] ? parent.children[0].width : 0)
    }
  }

  Item {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: Style.space(6)

    Rectangle {
      anchors.fill: parent
      radius: height / 2
      color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.12)
    }

    Rectangle {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      height: parent.height
      radius: height / 2
      color: root.fillColor
      width: Math.max(parent.height, parent.width * Math.max(0, Math.min(1, root.value / 100)))

      Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    }
  }
}
