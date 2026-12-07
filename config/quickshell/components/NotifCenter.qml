import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import qs.components

Item {
  id: root

  required property bool centerVisible
  required property var center
  required property int popupWidth
  required property var urgencyColor

  signal closeRequested
  signal clearRequested
  signal focusRequested(var notif)
  signal dismissRequested(var notif)
  signal removed(var notif)
  signal replyActiveChanged(bool active)

  PanelWindow {
    id: centerPanel
    anchors {
      top: true
      right: true
      bottom: true
    }
    margins {
      top: 18
      right: 18
      bottom: 18
    }
    exclusiveZone: 0
    color: "transparent"
    implicitWidth: root.popupWidth + 36
    implicitHeight: centerPanel.screen ? centerPanel.screen.height : 800
    visible: root.centerVisible
    WlrLayershell.namespace: "quickshell-notifications-center"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.centerVisible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Rectangle {
      anchors.fill: parent
      focus: true
      Keys.onEscapePressed: root.closeRequested()
      radius: 12
      color: Colors.tone(Colors.get("on_primary_fixed"), 0.5)
      border.width: 2
      border.color: Colors.tone(Colors.get("primary"), 0.3)

      layer.enabled: true
      layer.smooth: true
      layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: "#80000000"
        shadowVerticalOffset: 8
        shadowBlur: 2
        shadowOpacity: 1
      }
    }

    ColumnLayout {
      anchors {
        fill: parent
        topMargin: 14
        rightMargin: 14
        bottomMargin: 14
        leftMargin: 14
      }
      spacing: 10

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
          text: "Notifications"
          color: Colors.get("on_surface")
          font {
            family: "Caskaydia Cove NF"
            pointSize: 11
            weight: Font.DemiBold
          }
          leftPadding: 4
          Layout.fillWidth: true
        }

        Text {
          text: `󰑎 ${root.center.length}`
          color: Colors.get("on_surface_variant")
          font {
            family: "Caskaydia Cove NF"
            pointSize: 9
          }
          Layout.alignment: Qt.AlignVCenter
        }

        Rectangle {
          implicitWidth: clearText.implicitWidth + 16
          height: 24
          radius: 6
          color: "transparent"
          border.width: 1
          border.color: Colors.tone(Colors.get("primary"), 0.4)
          Layout.alignment: Qt.AlignVCenter

          Text {
            id: clearText
            anchors.centerIn: parent
            text: "󰅴 Clear"
            color: Colors.get("on_surface")
            font {
              family: "Caskaydia Cove NF"
              pointSize: 9
            }
          }

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.clearRequested();
              root.closeRequested();
            }
          }
        }

        Text {
          text: "󰅖"
          font.family: "Caskaydia Cove NF"
          font.pixelSize: 18
          padding: 4
          color: Colors.get("on_surface_variant")
          Layout.alignment: Qt.AlignVCenter

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.closeRequested()
          }
        }
      }

      Flickable {
        id: centerList
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentHeight: centerListColumn.height
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {
          policy: ScrollBar.AsNeeded
        }

        Column {
          id: centerListColumn
          width: parent.width
          spacing: 8

          Repeater {
            model: root.center

            delegate: Item {
              required property var modelData
              width: centerListColumn.width
              height: cardBody.height
              implicitHeight: cardBody.implicitHeight + 8

              NotifCard {
                id: cardBody
                width: parent.width
                notif: modelData
                accentColor: root.urgencyColor(modelData.urgency)
                onCloseRequested: root.dismissRequested(modelData)
                onReplyActiveChanged: root.replyActiveChanged(cardBody.replyActive)
              }

              TapHandler {
                enabled: !cardBody.replyActive
                acceptedButtons: Qt.LeftButton
                onTapped: root.focusRequested(modelData)
              }

              Connections {
                target: cardBody.notif

                function onClosed() {
                  root.removed(cardBody.notif);
                }
              }
            }
          }
        }
      }
    }
  }

  PanelWindow {
    anchors {
      left: true
      top: true
      right: true
      bottom: true
    }
    exclusiveZone: 0
    color: "transparent"
    visible: root.centerVisible
    WlrLayershell.namespace: "quickshell-notifications-center-backdrop"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
      cursorShape: Qt.ArrowCursor
      onClicked: root.closeRequested()
    }
  }
}
