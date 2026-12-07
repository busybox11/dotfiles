//@ pragma UseQApplication
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.modules

Scope {
  PanelWindow {
    id: bar

    anchors {
      top: true
      left: true
      right: true
    }

    readonly property var chromeByClass: ({
      spotify: "#000000",
      cursor: "background",
      code: "background",
      "org.gnome.nautilus": "background",
      equibop: "#160e13",
      kitty: "on_secondary_fixed",
      "zen-twilight": "#000000",
      helium: "#30191E",
      "com.t3tools.t3code": "background"
    })

    property int ipcRev: 0

    // focusedmon on 0.57 carries the workspace address, which Quickshell looks up
    // as a display name and then clears activeWorkspace. Fall back to the address.
    readonly property var workspace: {
      const _ = bar.ipcRev;
      const mon = Hyprland.monitorFor(screen);
      if (!mon)
        return null;
      if (mon.activeWorkspace)
        return mon.activeWorkspace;
      const ipc = mon.lastIpcObject?.activeWorkspace ?? null;
      if (!ipc)
        return null;
      const addr = ipc.address != null && String(ipc.address) !== "" ? String(ipc.address) : ipc.id > 0 ? String(ipc.id) : "";
      if (!addr)
        return null;
      return Hyprland.workspaces.values.find(w => w.address === addr) ?? null;
    }
    readonly property int windowCount: workspace?.toplevels.values.length ?? 0

    readonly property var mappedWindows: {
      const _ = windowCount;
      const __ = bar.ipcRev;
      const ws = workspace;
      if (!ws || ws.id < 1)
        return [];
      const addr = ws.address;
      return Hyprland.toplevels.values.filter(t => {
        const ipc = t.lastIpcObject;
        if (!ipc || ipc.mapped !== true || ipc.floating)
          return false;
        const w = ipc.workspace ?? {};
        const waddr = w.address != null && String(w.address) !== "" ? String(w.address) : w.id > 0 ? String(w.id) : "";
        return waddr === addr;
      });
    }

    readonly property var allowedChromePalette: [
      "background",
      "surface",
      "surface_dim",
      "surface_container_lowest",
      "surface_container_low",
      "surface_container",
      "on_secondary_fixed",
      "on_primary_fixed"
    ]

    property string sampledChromeColor: ""
    property var sampledByAddr: ({})
    property string samplingAddr: ""
    property bool pendingSample: false

    readonly property int mappedWindowCount: mappedWindows.length
    readonly property string soleWindowAddr: mappedWindowCount === 1
      ? String(mappedWindows[0].address || mappedWindows[0].lastIpcObject?.address || "")
      : ""
    readonly property string soleWindowKey: mappedWindowCount === 1
      ? `${workspace?.address ?? ""}:${soleWindowAddr}`
      : ""

    readonly property bool hasChrome: chromeFill !== ""

    readonly property string explicitChromeFill: {
      const _ = Colors.colors;
      if (mappedWindows.length !== 1)
        return "";
      const ipc = mappedWindows[0].lastIpcObject ?? {};
      const classes = [ipc.class, ipc.initialClass];
      for (const cls of classes) {
        const mapped = chromeByClass[(cls ?? "").toLowerCase()];
        if (!mapped)
          continue;
        return mapped.startsWith("#") ? mapped : Colors.get(mapped);
      }
      return "";
    }

    readonly property string chromeFill: explicitChromeFill !== "" ? explicitChromeFill : sampledChromeColor

    function syncChromeState() {
      if (explicitChromeFill !== "") {
        clearTimer.stop();
        sampleTimer.stop();
        pendingSample = false;
        sampledChromeColor = explicitChromeFill;
        return;
      }
      if (mappedWindowCount > 1) {
        clearTimer.stop();
        sampleTimer.stop();
        pendingSample = false;
        sampledChromeColor = "";
        return;
      }
      if (mappedWindowCount === 0) {
        sampleTimer.stop();
        pendingSample = false;
        if (!clearTimer.running)
          clearTimer.start();
        return;
      }
      clearTimer.stop();
      const cached = soleWindowAddr !== "" ? sampledByAddr[soleWindowAddr] : "";
      if (cached)
        sampledChromeColor = cached;
      sampleTimer.restart();
    }

    onExplicitChromeFillChanged: syncChromeState()
    onMappedWindowCountChanged: syncChromeState()
    onSoleWindowKeyChanged: syncChromeState()
    Component.onCompleted: syncChromeState()

    Connections {
      target: Colors
      function onColorsChanged() {
        bar.sampledByAddr = ({});
        bar.syncChromeState();
      }
    }

    function resolveSampledColor(hex) {
      if (!hex || !hex.startsWith("#"))
        return "";
      const target = Qt.color(hex);
      const luma = 0.2126 * target.r + 0.7152 * target.g + 0.0722 * target.b;
      let best = "";
      let bestDist = Infinity;
      for (const key of allowedChromePalette) {
        const candidateHex = Colors.get(key, "");
        if (!candidateHex)
          continue;
        const c = Qt.color(candidateHex);
        const dr = target.r - c.r;
        const dg = target.g - c.g;
        const db = target.b - c.b;
        const dist = dr * dr + dg * dg + db * db;
        if (dist < bestDist) {
          bestDist = dist;
          best = candidateHex;
        }
      }
      const snapThreshold = 12 / 255;
      if (luma > 0.35 || bestDist <= snapThreshold * snapThreshold)
        return best || hex;
      return hex;
    }

    Timer {
      id: clearTimer
      interval: 150
      repeat: false
      onTriggered: {
        if (bar.mappedWindowCount === 0 && bar.explicitChromeFill === "")
          bar.sampledChromeColor = "";
      }
    }

    Timer {
      id: sampleTimer
      interval: 200
      repeat: false
      onTriggered: {
        if (bar.explicitChromeFill !== "") {
          bar.sampledChromeColor = bar.explicitChromeFill;
          return;
        }
        if (bar.mappedWindowCount !== 1) {
          if (bar.mappedWindowCount > 1)
            bar.sampledChromeColor = "";
          else if (!clearTimer.running)
            clearTimer.start();
          return;
        }
        if (!bar.screen)
          return;
        if (sampleChrome.running) {
          bar.pendingSample = true;
          return;
        }
        const mon = Hyprland.monitorFor(bar.screen);
        const monIpc = mon?.lastIpcObject ?? {};
        if (monIpc.dpmsStatus === false)
          return;
        if ((monIpc.specialWorkspace?.name ?? "") !== "")
          return;
        const scale = monIpc.scale > 0 ? monIpc.scale : 1;
        const monX = Math.round(mon?.x ?? monIpc.x ?? 0);
        const monY = Math.round(mon?.y ?? monIpc.y ?? 0);
        const monW = Math.max(4, Math.round(bar.width > 0 ? bar.width : ((mon?.width ?? monIpc.width ?? 0) / scale)));
        const monH = Math.max(4, Math.round((mon?.height ?? monIpc.height ?? 1080) / scale));

        const winIpc = bar.mappedWindows[0]?.lastIpcObject ?? null;
        const winAt = Array.isArray(winIpc?.at) && winIpc.at.length === 2 ? winIpc.at : null;
        const winSize = Array.isArray(winIpc?.size) && winIpc.size.length === 2 ? winIpc.size : null;

        let x = winAt ? Math.round(winAt[0]) : monX;
        const minY = Math.round(monY + bar.implicitHeight);
        const baseY = winAt ? Math.round(winAt[1]) : minY;
        let y = Math.max(minY, Math.min(baseY + 1, monY + monH - 4));
        let w = winSize ? Math.round(winSize[0]) : monW;

        x = Math.max(monX, Math.min(x, monX + monW - 4));
        w = Math.max(4, Math.min(w, monX + monW - x));

        bar.samplingAddr = bar.soleWindowAddr;
        sampleChrome.command = [
          "sh", "-c",
          `grim -g "${x},${y} ${w}x4" -s 0.25 -t ppm - | tail -n +4 | od -An -tu1 -v | awk '{for(i=1;i<=NF;i++){c=++n%3;if(c==1)r=$i;else if(c==2)g=$i;else{b=$i;k=int(r/4)","int(g/4)","int(b/4);cnt[k]++;sr[k]+=r;sg[k]+=g;sb[k]+=b}}} END{best="";bc=0;for(k in cnt)if(cnt[k]>bc){bc=cnt[k];best=k} if(bc>0)printf "#%02x%02x%02x\\n",int(sr[best]/bc+0.5),int(sg[best]/bc+0.5),int(sb[best]/bc+0.5)}'`
        ];
        sampleChrome.running = true;
      }
    }

    Process {
      id: sampleChrome
      stdout: StdioCollector {
        onStreamFinished: {
          const hex = this.text.trim();
          const snapped = bar.resolveSampledColor(hex);
          if (snapped && bar.samplingAddr !== "" && bar.samplingAddr === bar.soleWindowAddr && bar.explicitChromeFill === "") {
            const next = Object.assign({}, bar.sampledByAddr);
            next[bar.samplingAddr] = snapped;
            bar.sampledByAddr = next;
            bar.sampledChromeColor = snapped;
            return;
          }
          if (bar.explicitChromeFill !== "") {
            bar.sampledChromeColor = bar.explicitChromeFill;
          } else if (bar.mappedWindowCount > 1) {
            bar.sampledChromeColor = "";
          } else if (bar.mappedWindowCount === 0 && !clearTimer.running) {
            clearTimer.start();
          }
        }
      }
      onExited: {
        if (bar.pendingSample) {
          bar.pendingSample = false;
          sampleTimer.restart();
        }
      }
    }

    color: "transparent"
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Bottom

    implicitHeight: 40
    exclusiveZone: 40

    // Hyprland emits v1 and v2 together. refreshToplevels() drops calls that
    // arrive while one is already in flight, so coalesce the burst and reread
    // once the reply has landed.
    Timer {
      id: hyprSync
      interval: 40
      repeat: false
      onTriggered: {
        Hyprland.refreshMonitors();
        Hyprland.refreshWorkspaces();
        Hyprland.refreshToplevels();
        hyprSettle.restart();
      }
    }

    Timer {
      id: hyprSettle
      interval: 80
      repeat: false
      onTriggered: bar.ipcRev++
    }

    Connections {
      target: Hyprland

      function onRawEvent(event) {
        const n = event.name;
        if (n.startsWith("windowtitle") || n.startsWith("activewindow"))
          return;
        if (n.includes("window") || n === "changefloatingmode" || n === "pin" || n.includes("workspace") || n.startsWith("focusedmon") || n.startsWith("activespecial") || n.startsWith("monitor"))
          hyprSync.restart();
      }
    }

    Rectangle {
      anchors.fill: parent
      visible: bar.hasChrome
      color: bar.chromeFill || "transparent"
    }

    Row {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      height: parent.height

      spacing: 24
      leftPadding: 12

      Workspaces {
        anchors.verticalCenter: parent.verticalCenter
      }

      Row {
        spacing: 8
        anchors.verticalCenter: parent.verticalCenter

        Cpu {
          anchors.verticalCenter: parent.verticalCenter
        }
        Gpu {
          anchors.verticalCenter: parent.verticalCenter
        }
        Mem {
          anchors.verticalCenter: parent.verticalCenter
        }
      }

      Thermal {
        anchors.verticalCenter: parent.verticalCenter
      }

      Power {
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    NowPlaying {
      anchors.centerIn: parent
    }

    Row {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      height: parent.height

      spacing: 20

      Disk {
        anchors.verticalCenter: parent.verticalCenter
      }

      BtBattery {
        anchors.verticalCenter: parent.verticalCenter
      }
      Volume {
        anchors.verticalCenter: parent.verticalCenter
      }

      Battery {
        anchors.verticalCenter: parent.verticalCenter
      }

      SysTray {
        anchors.verticalCenter: parent.verticalCenter
      }

      NotificationIndicator {
        anchors.verticalCenter: parent.verticalCenter
      }

      Clock {
        rightPadding: 20
        anchors.verticalCenter: parent.verticalCenter
      }
    }
  }

  Osd {}

  Notifications {
    id: notifications
  }
}
