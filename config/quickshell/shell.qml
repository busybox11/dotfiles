//@ pragma UseQApplication
import Quickshell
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

    color: "transparent"
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Bottom

    implicitHeight: 40
    exclusiveZone: 40

    BarChrome {
      anchors.fill: parent
      bar: bar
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
