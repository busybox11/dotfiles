import Quickshell
import Quickshell.Io
import QtQuick
import qs.components

Monitor {
  id: root

  property string backend: ""
  property string sysfsPath: ""
  property int intelCol: -1

  property bool nvidiaMode: Quickshell.env("HYPR_GPU_MODE") === "nvidia"
  property bool dualGpu: false

  onNvidiaModeChanged: {
    if (root.nvidiaMode)
      root.backend = "nvidia";
  }

  Component.onCompleted: {
    if (root.nvidiaMode)
      root.backend = "nvidia";
  }

  icon: root.dualGpu
        ? (root.nvidiaMode ? "󰢮" : "")
        : "󰇄"
  style: "graph"

  function parseBusy(text) {
    const val = Number(String(text).trim().split("\n")[0]);
    if (!Number.isNaN(val))
      root.pushSample(val);
  }

  function parseIntelCsv(line) {
    const cols = String(line).trim().split(",");
    if (cols.length < 2)
      return;

    if (root.intelCol < 0) {
      const i = cols.findIndex(c => /RCS|Render/i.test(c));
      root.intelCol = i >= 0 ? i : 6;
      if (i >= 0)
        return;
    }

    const val = Number(cols[root.intelCol]);
    if (!Number.isNaN(val))
      root.pushSample(val);
  }

  Process {
    command: ["bash", Quickshell.shellPath("scripts/gpu-power-paths.sh")]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        const lines = String(this.text).split("\n");
        root.dualGpu = lines[3]?.trim() === "yes";
        if (root.nvidiaMode)
          return;
        const out = lines[4]?.trim() ?? "";
        const i = out.indexOf(":");
        if (i > 0) {
          root.backend = out.slice(0, i);
          root.sysfsPath = out.slice(i + 1);
        } else {
          root.backend = out || "nvidia";
          root.sysfsPath = "";
        }
      }
    }
  }

  FileView {
    id: sysfsFile
    path: root.sysfsPath
    onLoaded: root.parseBusy(text())
  }

  Process {
    running: root.backend === "intel"
    command: ["stdbuf", "-oL", "intel_gpu_top", "-c", "-s", "1000", "-o", "-"]
    stdout: SplitParser {
      onRead: line => root.parseIntelCsv(line)
    }
  }

  Process {
    id: nvidiaProc
    command: ["nvidia-smi", "--query-gpu=utilization.gpu", "--format=csv,noheader,nounits"]
    stdout: StdioCollector {
      onStreamFinished: root.parseBusy(this.text)
    }
  }

  Timer {
    interval: 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      if (root.backend === "nvidia")
        nvidiaProc.running = true;
      else if (root.sysfsPath.length)
        sysfsFile.reload();
    }
  }
}
