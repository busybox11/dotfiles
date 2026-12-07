import Quickshell
import QtQuick
import qs.components

PopupWindow {
  id: popout

  required property Item anchorItem
  required property bool open
  required property real totalWatts
  required property color plotColor
  required property color apuColor
  required property color gpuColor
  required property var samples
  required property var apuHistory
  required property var gpuHistory
  required property int maxSamples
  required property real critAt
  required property real apuWatts
  required property real gpuWatts
  required property real miscWatts
  required property bool gpuAwake
  required property string nvidiaStatusPath
  required property string nvidiaProcPowerPath
  required property string remainingText

  signal chartReady

  function requestPaint() {
    chart.requestPaint();
  }

  visible: open && anchorItem.visible
  anchor.item: anchorItem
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
          text: `${popout.totalWatts.toFixed(2)} W`
          color: popout.plotColor
          font.weight: Font.Bold
        }
      }

      Rectangle {
        width: parent.width
        height: 76
        radius: 8
        color: Colors.get("surface_container_low", "#181825")

        PowerDrawChart {
          id: chart
          anchors.fill: parent
          anchors.margins: 6
          samples: popout.samples
          apuHistory: popout.apuHistory
          gpuHistory: popout.gpuHistory
          maxSamples: popout.maxSamples
          critAt: popout.critAt
          plotColor: popout.plotColor
          apuColor: popout.apuColor
          gpuColor: popout.gpuColor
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
              color: popout.apuColor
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
            text: Number.isFinite(popout.apuWatts) ? `${popout.apuWatts.toFixed(2)} W` : "N/A"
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
              color: popout.gpuAwake ? Colors.warning : popout.gpuColor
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
              if (Number.isFinite(popout.gpuWatts) && popout.gpuWatts > 0)
                return `${popout.gpuWatts.toFixed(2)} W`;
              if (popout.gpuAwake)
                return popout.nvidiaStatusPath.length === 0 ? "Awake (Blocked)" : "Awake";
              return (popout.nvidiaStatusPath.length > 0 || popout.nvidiaProcPowerPath.length > 0)
                ? "D3cold"
                : "Off";
            }
            color: popout.gpuAwake ? Colors.warning : Colors.get("on_surface", "#ffffff")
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
            text: Number.isFinite(popout.miscWatts) ? `${popout.miscWatts.toFixed(2)} W` : "N/A"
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
            text: popout.remainingText
            color: Colors.get("on_surface", "#ffffff")
          }
        }
      }
    }
  }
}
