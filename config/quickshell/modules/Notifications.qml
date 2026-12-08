import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import Quickshell.Wayland
import QtQuick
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

  NotifCenter {
    centerVisible: root.centerVisible
    center: root.center
    popupWidth: root.popupWidth
    urgencyColor: root.urgencyColor
    onCloseRequested: root.centerVisible = false
    onClearRequested: root.clearAll()
    onFocusRequested: notif => root.focusApp(notif)
    onDismissRequested: notif => root.dismissNotif(notif)
    onRemoved: notif => root.removeNotif(notif)
    onReplyActiveChanged: active => root.replyActive = active
  }
}
