import Quickshell
import Quickshell.Hyprland
import QtQuick
import Qt5Compat.GraphicalEffects
import qs.components

MouseArea {
  id: root

  // Hyprland 0.57+ events reshuffle the workspace model; bump this so the
  // sorted id list is rebuilt after those events, not in socket order.
  property int rev: 0
  readonly property var workspace1: {
    const _ = root.rev;
    return Hyprland.workspaces.values.find(w => w.id === 1) ?? null;
  }
  readonly property var orderedIds: {
    const _ = root.rev;
    const ids = [];
    for (const w of Hyprland.workspaces.values) {
      if (w && w.id > 1)
        ids.push(w.id);
    }
    ids.sort((a, b) => a - b);
    return ids;
  }

  implicitWidth: row.implicitWidth
  implicitHeight: 40
  acceptedButtons: Qt.NoButton

  function workspaceById(id) {
    return Hyprland.workspaces.values.find(w => w.id === id) ?? null;
  }

  function withAlpha(hex, a) {
    const c = Qt.color(hex);
    return Qt.rgba(c.r, c.g, c.b, a);
  }

  function hasTag(workspace, tag) {
    if (!workspace)
      return false;
    for (const t of workspace.toplevels.values) {
      const tags = t.lastIpcObject?.tags ?? [];
      if (tags.includes(tag))
        return true;
    }
    return workspace.urgent && tag === "urgent";
  }

  function entryColor(workspace, isLogo = false) {
    if (!workspace)
      return withAlpha(Colors.get("primary"), 0.4);
    if (hasTag(workspace, "urgent") && !workspace.focused)
      return "#d35d6e";
    if (hasTag(workspace, "bell") && !workspace.focused)
      return "#dc8746";
    if (workspace.focused)
      return Colors.get("primary_fixed");
    if (workspace.active)
      return withAlpha(Colors.get("primary"), !isLogo ? 0.75 : 1);
    return withAlpha(Colors.get("primary"), !isLogo ? 0.4 : 1);
  }

  function logoOpacity(workspace) {
    if (!workspace)
      return 0.75;
    if (workspace.focused)
      return 1;
    if (hasTag(workspace, "urgent") || hasTag(workspace, "bell"))
      return 0.85;
    return 0.4;
  }
  
  // Focus by addressable id. activate() sends the display name, and on
  // Hyprland 0.57 a display name (the default_name icon) creates a new workspace.
  function switchWorkspace(target) {
    const id = Number(target);
    const numeric = Number.isInteger(id) && id > 0 && String(id) === String(target);
    if (Hyprland.usingLua) {
      if (numeric) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`);
      } else {
        const escaped = String(target).replace(/\\/g, "\\\\").replace(/"/g, "\\\"");
        Hyprland.dispatch(`hl.dsp.focus({ workspace = "${escaped}" })`);
      }
    } else if (numeric) {
      Hyprland.dispatch(`workspace ${id}`);
    } else {
      Hyprland.dispatch(`workspace name:${target}`);
    }
  }

  Connections {
    target: Hyprland

    function onRawEvent(event) {
      const n = event.name;
      if (n.includes("workspace") || n.startsWith("focusedmon") || n.startsWith("activespecial"))
        root.rev++;
    }
  }

  onWheel: event => {
    const current = Hyprland.focusedWorkspace?.id ?? 1;
    const next = Math.min(10, Math.max(1, current + (event.angleDelta.y < 0 ? 1 : -1)));
    if (next !== current)
      switchWorkspace(next);
  }

  Row {
    id: row
    anchors.verticalCenter: parent.verticalCenter

    MouseArea {
      id: ws1
      implicitWidth: 40
      implicitHeight: 40
      anchors.verticalCenter: parent.verticalCenter
      cursorShape: Qt.PointingHandCursor
      onClicked: switchWorkspace(1);

      Image {
        id: logo
        anchors.centerIn: parent
        width: 26
        height: 16
        source: Qt.resolvedUrl("../assets/nina_widget.svg")
        sourceSize: Qt.size(26, 16)
        asynchronous: true
        visible: false
      }

      ColorOverlay {
        anchors.fill: logo
        source: logo
        color: root.entryColor(root.workspace1, true)
        opacity: root.logoOpacity(root.workspace1)
      }
    }

    Repeater {
      model: root.orderedIds

      MouseArea {
        id: entry

        required property var modelData

        readonly property var workspace: {
          const _ = root.rev;
          return root.workspaceById(entry.modelData);
        }

        implicitWidth: 26
        implicitHeight: 40
        anchors.verticalCenter: parent.verticalCenter
        cursorShape: Qt.PointingHandCursor
        onClicked: root.switchWorkspace(modelData)

        BarText {
          id: label
          anchors.centerIn: parent
          text: {
            const ws = entry.workspace;
            const ipcName = ws?.lastIpcObject?.name ?? "";
            return ipcName !== "" ? ipcName : (ws?.name || String(entry.modelData));
          }
          color: root.entryColor(entry.workspace, false)
        }
      }
    }
  }
}
