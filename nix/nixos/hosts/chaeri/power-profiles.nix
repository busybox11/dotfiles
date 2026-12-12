{ pkgs, lib, ... }:
let
  mkScript =
    name: runtimeInputs: path:
    pkgs.writeShellApplication {
      inherit name runtimeInputs;
      text = builtins.readFile path;
    };

  apply = mkScript "chaeri-power-apply" [
    pkgs.util-linux
    pkgs.ryzenadj
    pkgs.iw
    pkgs.gnused
  ] ./power/apply.sh;

  watcher = mkScript "chaeri-power-watcher" [
    pkgs.coreutils
    pkgs.dbus
    apply
  ] ./power/watch.sh;

  edpRefresh = mkScript "chaeri-edp-refresh" [
    pkgs.coreutils
    pkgs.dbus
    pkgs.hyprland
    pkgs.jq
  ] ./power/edp-refresh.sh;

  btIdle = mkScript "chaeri-bt-idle" [
    pkgs.coreutils
    pkgs.dbus
    pkgs.systemd
    pkgs.jq
  ] ./power/bt-idle.sh;
in
{
  systemd.services.chaeri-power-watcher = {
    description = "Sync boost/ABM/WiFi/battery TDP with asusd profile and AC";
    wantedBy = [ "multi-user.target" ];
    after = [
      "asusd.service"
      "systemd-udev-settle.service"
      "systemd-modules-load.service"
      "upower.service"
    ];
    serviceConfig = {
      Type = "simple";
      ExecStart = lib.getExe watcher;
      Restart = "on-failure";
      RestartSec = 2;
      SyslogIdentifier = "chaeri-power";
    };
  };

  systemd.services.chaeri-power-resume = {
    description = "Re-apply chaeri power profile after resume";
    wantedBy = [
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];
    after = [
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 2";
      ExecStart = lib.getExe apply;
      SyslogIdentifier = "chaeri-power";
    };
  };

  systemd.services.chaeri-bt-idle = {
    description = "Power off idle Bluetooth after 5m on battery";
    wantedBy = [ "multi-user.target" ];
    after = [
      "bluetooth.service"
      "upower.service"
      "dbus.service"
    ];
    serviceConfig = {
      Type = "simple";
      ExecStart = lib.getExe btIdle;
      Restart = "on-failure";
      RestartSec = 2;
      SyslogIdentifier = "chaeri-bt-idle";
    };
  };

  systemd.user.services.chaeri-edp-refresh = {
    description = "eDP refresh: 60Hz Quiet+battery, else 120Hz";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = lib.getExe edpRefresh;
      Restart = "on-failure";
      RestartSec = 2;
      SyslogIdentifier = "chaeri-edp-refresh";
    };
  };
}
