import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import qs.components

Monitor {
  id: root

  icon: "󰂄"
  style: "text"
  warnAt: 25
  critAt: 35
  lowIsBad: false

  readonly property var bat: UPower.displayDevice
  readonly property bool discharging: bat?.state === UPowerDeviceState.Discharging

  visible: !!(bat?.ready && bat?.isPresent && bat?.isLaptopBattery && discharging)

  // Display device has no nativePath; look up the real battery for uevent.
  readonly property var battery: (UPower.devices?.values ?? [])
    .find(d => d?.isPresent && d?.isLaptopBattery) ?? bat
  readonly property string ueventPath: battery?.nativePath
    ? `/sys/class/power_supply/${battery.nativePath}/uevent`
    : ""

  property bool popoutOpen: false
  property var apuHistory: []
  property var gpuHistory: []

  readonly property color apuColor: Colors.get("cyan", "#82d3e2")
  readonly property color gpuColor: Colors.get("green", "#b7d085")

  property string amdgpuPowerPath: ""
  property string nvidiaStatusPath: ""
  property string nvidiaProcPowerPath: ""
  property bool gpuAwake: false
  property real apuWatts: NaN
  property real gpuWatts: NaN
  property real energyWh: NaN

  readonly property string remainingText: {
    const wh = Number.isFinite(root.energyWh) ? root.energyWh : (bat?.energy ?? NaN);
    let secs = NaN;
    if (Number.isFinite(wh) && wh > 0 && root.value > 0.1)
      secs = (wh / root.value) * 3600;
    else if ((bat?.timeToEmpty ?? 0) > 0)
      secs = bat.timeToEmpty;

    if (!Number.isFinite(secs) || secs <= 0)
      return "N/A";
    const totalMins = Math.round(secs / 60);
    const h = Math.floor(totalMins / 60);
    const m = totalMins % 60;
    return h > 0 ? `${h}h ${m}m` : `${m}m`;
  }

  readonly property real miscWatts: {
    if (!Number.isFinite(root.value))
      return NaN;
    const apu = Number.isFinite(root.apuWatts) ? root.apuWatts : 0;
    const gpu = Number.isFinite(root.gpuWatts) ? root.gpuWatts : 0;
    return Number.isFinite(root.apuWatts) || Number.isFinite(root.gpuWatts)
      ? Math.max(0, root.value - apu - gpu)
      : NaN;
  }

  value: bat?.changeRate ?? 0
  text: `${(value).toFixed(1)}W`

  onDischargingChanged: {
    if (root.discharging)
      return;
    root.history = [];
    root.apuHistory = [];
    root.gpuHistory = [];
    root.energyWh = NaN;
    root.apuWatts = NaN;
    root.gpuWatts = NaN;
    root.gpuAwake = false;
    root.popoutOpen = false;
  }

  function sample() {
    let cur = NaN, volt = NaN, power = NaN, energy = NaN, charge = NaN;
    uevent.reload();
    for (const line of uevent.text().trim().split("\n")) {
      const eq = line.indexOf("=");
      if (eq < 0)
        continue;
      const v = Number(line.slice(eq + 1));
      if (!Number.isFinite(v))
        continue;
      const key = line.slice(0, eq);
      if (key === "POWER_SUPPLY_POWER_NOW")
        power = v;
      else if (key === "POWER_SUPPLY_CURRENT_NOW")
        cur = v;
      else if (key === "POWER_SUPPLY_VOLTAGE_NOW")
        volt = v;
      else if (key === "POWER_SUPPLY_ENERGY_NOW")
        energy = v;
      else if (key === "POWER_SUPPLY_CHARGE_NOW")
        charge = v;
    }

    const wh = Number.isFinite(energy) ? energy / 1e6
      : Number.isFinite(charge) && volt > 0 ? (charge * volt) / 1e12
      : NaN;
    if (Number.isFinite(wh))
      root.energyWh = wh;

    const raw = Number.isFinite(power) ? Math.abs(power) / 1e6
      : Number.isFinite(cur) && volt > 0 ? Math.abs(cur * volt) / 1e12
      : NaN;
    if (!Number.isFinite(raw))
      return;

    root.pushSample(raw);
    root.sampleApu();
    root.sampleGpu();

    const apuSample = Number.isFinite(root.apuWatts) ? root.apuWatts : 0;
    const gpuSample = Number.isFinite(root.gpuWatts) ? root.gpuWatts : 0;
    const nextApu = root.apuHistory.concat([apuSample]);
    root.apuHistory = nextApu.length > root.maxSamples
      ? nextApu.slice(nextApu.length - root.maxSamples)
      : nextApu;
    const nextGpu = root.gpuHistory.concat([gpuSample]);
    root.gpuHistory = nextGpu.length > root.maxSamples
      ? nextGpu.slice(nextGpu.length - root.maxSamples)
      : nextGpu;

    if (root.popoutOpen)
      popoutGraph.requestPaint();
  }

  function sampleGpu() {
    let awake = false;

    if (root.nvidiaProcPowerPath.length > 0) {
      nvidiaProcPower.reload();
      if (/Video Memory:\s*Active/i.test(nvidiaProcPower.text()))
        awake = true;
    }

    if (root.nvidiaStatusPath.length > 0) {
      nvidiaStatus.reload();
      if (nvidiaStatus.text().trim() === "active") {
        awake = true;
        if (!nvidiaSmi.running)
          nvidiaSmi.running = true;
      } else {
        root.gpuWatts = 0;
      }
    } else {
      root.gpuWatts = NaN;
    }

    root.gpuAwake = awake;
  }

  function sampleApu() {
    if (root.amdgpuPowerPath.length === 0) {
      root.apuWatts = NaN;
      return;
    }
    amdgpuPower.reload();
    const uw = Number(amdgpuPower.text().trim());
    root.apuWatts = Number.isFinite(uw) && uw >= 0 ? uw / 1e6 : NaN;
  }

  FileView {
    id: uevent
    path: root.ueventPath
    blockAllReads: true
    printErrors: false
  }

  FileView {
    id: amdgpuPower
    path: root.amdgpuPowerPath
    blockAllReads: true
    printErrors: false
  }

  FileView {
    id: nvidiaStatus
    path: root.nvidiaStatusPath
    blockAllReads: true
    printErrors: false
  }

  FileView {
    id: nvidiaProcPower
    path: root.nvidiaProcPowerPath
    blockAllReads: true
    printErrors: false
  }

  Process {
    id: pathDetect
    command: ["bash", Quickshell.shellPath("scripts/gpu-power-paths.sh")]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        const lines = String(this.text).split("\n");
        if (lines[0]?.trim().length)
          root.amdgpuPowerPath = lines[0].trim();
        if (lines[1]?.trim().length)
          root.nvidiaStatusPath = lines[1].trim();
        if (lines[2]?.trim().length)
          root.nvidiaProcPowerPath = lines[2].trim();
      }
    }
  }

  // Don't call nvidia-smi unless already active (avoids waking D3cold).
  Process {
    id: nvidiaSmi
    command: ["nvidia-smi", "--query-gpu=power.draw", "--format=csv,noheader,nounits"]
    stdout: StdioCollector {
      onStreamFinished: {
        const line = String(this.text).trim().split("\n")[0];
        const v = Number(line);
        root.gpuWatts = Number.isFinite(v) ? v : NaN;
        if (Number.isFinite(v) && root.gpuHistory.length > 0) {
          const next = root.gpuHistory.slice();
          next[next.length - 1] = v;
          root.gpuHistory = next;
          if (root.popoutOpen)
            popoutGraph.requestPaint();
        }
      }
    }
  }

  Timer {
    interval: 2000
    running: root.discharging
    repeat: true
    triggeredOnStart: true
    onTriggered: root.sample()
  }

  Rectangle {
    visible: root.gpuAwake && root.discharging
    x: root.style === "text" ? parent.width + 4
      : root.isGraphText ? parent.width - width - 2
      : 13
    y: root.showsInlineText ? (parent.height - height) / 2 : 10
    width: 6
    height: 6
    radius: 3
    z: 3
    color: Colors.warning
    border.width: 1
    border.color: Colors.get("background", "#161217")
  }

  MouseArea {
    anchors.fill: parent
    anchors.leftMargin: 28
    z: 2
    cursorShape: Qt.PointingHandCursor
    onClicked: {
      root.popoutOpen = !root.popoutOpen;
      if (root.popoutOpen) {
        root.sampleApu();
        root.sampleGpu();
        popoutGraph.requestPaint();
      }
    }
  }

  PopupWindow {
    id: popout
    visible: root.popoutOpen && root.visible
    anchor.item: root
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 8
    implicitWidth: 260
    implicitHeight: popoutCol.implicitHeight + 24
    color: "transparent"

    Rectangle {
      anchors.fill: parent
      radius: 12
      color: Colors.get("surface_container", "#1e1e2e")
      border.width: 1
      border.color: Colors.get("outline_variant", "#444444")

      Column {
        id: popoutCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 10

        Item {
          width: parent.width
          height: totalVal.implicitHeight
          BarText {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Power Draw"
            color: Colors.get("on_surface", "#ffffff")
            font.weight: Font.DemiBold
          }
          BarText {
            id: totalVal
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: `${root.value.toFixed(2)} W`
            color: root.plotColor
            font.weight: Font.Bold
          }
        }

        Rectangle {
          width: parent.width
          height: 76
          radius: 8
          color: Colors.get("surface_container_low", "#181825")

          PowerDrawChart {
            id: popoutGraph
            anchors.fill: parent
            anchors.margins: 6
            samples: root.history
            apuHistory: root.apuHistory
            gpuHistory: root.gpuHistory
            maxSamples: root.maxSamples
            critAt: root.critAt
            plotColor: root.plotColor
            apuColor: root.apuColor
            gpuColor: root.gpuColor
          }
        }

        Column {
          width: parent.width
          spacing: 4

          Item {
            width: parent.width
            height: apuVal.implicitHeight
            Row {
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              spacing: 6
              Rectangle {
                width: 7
                height: 7
                radius: 3.5
                anchors.verticalCenter: parent.verticalCenter
                color: root.apuColor
              }
              BarText {
                text: "APU"
                color: Colors.get("on_surface_variant", "#aaaaaa")
              }
            }
            BarText {
              id: apuVal
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              text: Number.isFinite(root.apuWatts) ? `${root.apuWatts.toFixed(2)} W` : "N/A"
              color: Colors.get("on_surface", "#ffffff")
            }
          }

          Item {
            width: parent.width
            height: gpuVal.implicitHeight
            Row {
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              spacing: 6
              Rectangle {
                width: 7
                height: 7
                radius: 3.5
                anchors.verticalCenter: parent.verticalCenter
                color: root.gpuAwake ? Colors.warning : root.gpuColor
              }
              BarText {
                text: "NVIDIA dGPU"
                color: Colors.get("on_surface_variant", "#aaaaaa")
              }
            }
            BarText {
              id: gpuVal
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              text: {
                if (Number.isFinite(root.gpuWatts) && root.gpuWatts > 0)
                  return `${root.gpuWatts.toFixed(2)} W`;
                if (root.gpuAwake)
                  return root.nvidiaStatusPath.length === 0 ? "Awake (Blocked)" : "Awake";
                return (root.nvidiaStatusPath.length > 0 || root.nvidiaProcPowerPath.length > 0)
                  ? "D3cold"
                  : "Off";
              }
              color: root.gpuAwake ? Colors.warning : Colors.get("on_surface", "#ffffff")
            }
          }

          Item {
            width: parent.width
            height: miscVal.implicitHeight
            BarText {
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              text: "Display + Misc"
              color: Colors.get("on_surface_variant", "#aaaaaa")
            }
            BarText {
              id: miscVal
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              text: Number.isFinite(root.miscWatts) ? `${root.miscWatts.toFixed(2)} W` : "N/A"
              color: Colors.get("on_surface", "#ffffff")
            }
          }

          Rectangle {
            width: parent.width
            height: 1
            color: Colors.get("outline_variant", "#444444")
            opacity: 0.5
          }

          Item {
            width: parent.width
            height: remVal.implicitHeight
            BarText {
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              text: "Est. Remaining"
              color: Colors.get("on_surface_variant", "#aaaaaa")
            }
            BarText {
              id: remVal
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              text: root.remainingText
              color: Colors.get("on_surface", "#ffffff")
            }
          }
        }
      }
    }
  }
}
