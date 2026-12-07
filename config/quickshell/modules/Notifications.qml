import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import qs.components

Scope {
  id: root

  readonly property int lowMs: 5000
  readonly property int normalMs: 7000
  readonly property int criticalMs: 0
  readonly property int popupWidth: 400

  property bool dnd: false
  property bool replyActive: false
  property bool centerVisible: false
  property var notifications: []
  property var center: []

  function tone(c, a) {
    const col = Qt.color(c);
    return Qt.rgba(col.r, col.g, col.b, a);
  }

  function lighten(c, t) {
    const col = Qt.color(c);
    return Qt.rgba(col.r + (1 - col.r) * t, col.g + (1 - col.g) * t, col.b + (1 - col.b) * t, 1);
  }

  function urgencyColor(urgency) {
    switch (urgency) {
    case NotificationUrgency.Critical:
      return Colors.critical;
    case NotificationUrgency.Low:
      return Colors.get("outline");
    default:
      return Colors.get("primary");
    }
  }

  function timeoutFor(notif) {
    if (notif.resident)
      return 0;
    if (notif.expireTimeout > 0)
      return notif.expireTimeout;
    switch (notif.urgency) {
    case NotificationUrgency.Critical:
      return root.criticalMs;
    case NotificationUrgency.Low:
      return root.lowMs;
    default:
      return root.normalMs;
    }
  }

  function removeNotif(notif, fromCenter = true) {
    if (notif.hasInlineReply)
      root.replyActive = false;
    root.notifications = root.notifications.filter(n => n !== notif);
    if (fromCenter)
      root.center = root.center.filter(n => n !== notif);
  }

  function popupRemove(notif) {
    root.removeNotif(notif, false);
  }

  function focusApp(notif) {
    const candidates = [];
    if (notif.desktopEntry.length > 0)
      candidates.push(notif.desktopEntry.toLowerCase());
    if (notif.appName.length > 0)
      candidates.push(notif.appName.toLowerCase());

    for (const toplevel of Hyprland.toplevels.values) {
      if (!toplevel.lastIpcObject)
        continue;
      const cls = (toplevel.lastIpcObject.class ?? "").toLowerCase();
      const initial = (toplevel.lastIpcObject.initialClass ?? "").toLowerCase();
      for (const c of candidates) {
        if (cls === c || initial === c) {
          if (Hyprland.usingLua)
            Hyprland.dispatch(`hl.dsp.focus({ window = 'address:0x${toplevel.address}' })`);
          else
            Hyprland.dispatch(`focuswindow address:0x${toplevel.address}`);
          return;
        }
      }
    }
  }

  function dismissNotif(notif) {
    if (notif)
      notif.dismiss();
  }

  function clearAll() {
    root.center.slice().forEach(n => n.dismiss());
  }

  function toggleCenter() {
    root.centerVisible = !root.centerVisible;
  }

  function toggleDnd() {
    root.dnd = !root.dnd;
    if (root.dnd)
      root.notifications.slice().forEach(n => {
        if (n.urgency !== NotificationUrgency.Critical)
          n.dismiss();
      });
  }

  NotificationServer {
    id: server
    keepOnReload: false
    actionsSupported: true
    imageSupported: true
    bodyHyperlinksSupported: true
    bodyMarkupSupported: true
    persistenceSupported: true
    inlineReplySupported: true

    onNotification: notif => {
      if (root.dnd && notif.urgency !== NotificationUrgency.Critical) {
        notif.tracked = false;
        return;
      }
      notif.tracked = true;
      notif.sentAt = Date.now();
      root.notifications = [notif, ...root.notifications];
      root.center = [notif, ...root.center].slice(0, 50);
    }
  }

  IpcHandler {
    target: "notifications"

    function toggleDnd(): void {
      root.toggleDnd();
    }

    function setDnd(on: bool): void {
      root.dnd = on;
      if (on)
        root.notifications.slice().forEach(n => {
          if (n.urgency !== NotificationUrgency.Critical)
            n.dismiss();
        });
    }

    function clearAll(): void {
      root.clearAll();
    }

    function toggleCenter(): void {
      root.toggleCenter();
    }

    function setCenter(on: bool): void {
      root.centerVisible = on;
    }

    function test(): void {
      Quickshell.execDetached(["notify-send", "-u", "low", "-a", "quickshell", "Low urgency", "Test notification body."]);
      Quickshell.execDetached(["notify-send", "-a", "quickshell", "Normal urgency", "Test notification body."]);
      Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "quickshell", "Critical urgency", "Test notification body."]);
    }
  }

  PanelWindow {
    anchors {
      top: true
      right: true
    }
    exclusiveZone: 0
    color: "transparent"
    implicitWidth: root.popupWidth + 36
    implicitHeight: stack.height + 36
    visible: root.notifications.length > 0
    focusable: root.replyActive
    WlrLayershell.namespace: "quickshell-notifications"

    Column {
      id: stack
      anchors {
        top: parent.top
        right: parent.right
      }
      topPadding: 18
      rightPadding: 18
      bottomPadding: 18
      leftPadding: 18
      width: root.popupWidth + 36
      spacing: 8

      Repeater {
        model: root.notifications

        delegate: NotifPopup {
          required property var modelData
          notif: modelData
          accentColor: root.urgencyColor(modelData.urgency)
          dismissMs: root.timeoutFor(modelData)
          popupWidth: root.popupWidth
          onFocusRequested: root.focusApp(notif)
          onDismissRequested: root.dismissNotif(notif)
          onPopupOnlyRemove: root.popupRemove(notif)
          onClosed: root.removeNotif(notif)
          onReplyActiveChanged: active => root.replyActive = active
        }
      }
    }
  }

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
      id: panelBg
      anchors.fill: parent
      focus: true
      Keys.onEscapePressed: root.centerVisible = false
      radius: 12
      color: root.tone(Colors.get("on_primary_fixed"), 0.5)
      border.width: 2
      border.color: root.tone(Colors.get("primary"), 0.3)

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
      id: centerLayout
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
          border.color: root.tone(Colors.get("primary"), 0.4)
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
              root.clearAll();
              root.centerVisible = false;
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
            onClicked: root.centerVisible = false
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
                onCloseRequested: root.dismissNotif(modelData)
                onReplyActiveChanged: root.replyActive = cardBody.replyActive
              }

              TapHandler {
                enabled: !cardBody.replyActive
                acceptedButtons: Qt.LeftButton
                onTapped: root.focusApp(modelData)
              }

              Connections {
                target: cardBody.notif

                function onClosed() {
                  root.removeNotif(cardBody.notif);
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
      onClicked: root.centerVisible = false
    }
  }
}
