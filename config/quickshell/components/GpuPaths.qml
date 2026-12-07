pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  property string amdgpuPowerPath: ""
  property string nvidiaStatusPath: ""
  property string nvidiaProcPowerPath: ""
  property bool dualGpu: false
  property string utilBackend: ""
  property string utilSysfsPath: ""
  property bool ready: false

  Process {
    command: ["bash", Quickshell.shellPath("scripts/gpu-power-paths.sh")]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        const lines = String(this.text).split("\n");
        root.amdgpuPowerPath = lines[0]?.trim() ?? "";
        root.nvidiaStatusPath = lines[1]?.trim() ?? "";
        root.nvidiaProcPowerPath = lines[2]?.trim() ?? "";
        root.dualGpu = lines[3]?.trim() === "yes";
        const util = lines[4]?.trim() ?? "";
        const i = util.indexOf(":");
        if (i > 0) {
          root.utilBackend = util.slice(0, i);
          root.utilSysfsPath = util.slice(i + 1);
        } else {
          root.utilBackend = util;
          root.utilSysfsPath = "";
        }
        root.ready = true;
      }
    }
  }
}
