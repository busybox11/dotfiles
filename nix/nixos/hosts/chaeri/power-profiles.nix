{ pkgs, lib, ... }:
let
  # STAPM/PPT owner; keep ryzen-co.applyPowerLimits = false.
  apply = pkgs.writeShellApplication {
    name = "chaeri-power-apply";
    runtimeInputs = [
      pkgs.util-linux
      pkgs.ryzenadj
      pkgs.iw
      pkgs.gnused
    ];
    text = builtins.readFile ./power/apply.sh;
  };

  watcher = pkgs.writeShellApplication {
    name = "chaeri-power-watcher";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.dbus
      apply
    ];
    text = builtins.readFile ./power/watch.sh;
  };

  edpRefresh = pkgs.writeShellApplication {
    name = "chaeri-edp-refresh";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.dbus
      pkgs.hyprland
      pkgs.jq
    ];
    text = builtins.readFile ./power/edp-refresh.sh;
  };

  btIdle = pkgs.writeShellApplication {
    name = "chaeri-bt-idle";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.dbus
      pkgs.systemd
      pkgs.jq
    ];
    text = builtins.readFile ./power/bt-idle.sh;
  };
in
{
  systemd.services.chaeri-power-watcher = {
    description = "Sync CPU boost, iGPU DPM, ABM, WiFi power_save, and Ryzen TDP with asusd profile and AC state";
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
    description = "Power off idle Bluetooth adapter after 5 minutes on battery";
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
    description = "Switch chaeri eDP-1 refresh rate (60Hz battery Quiet, 120Hz otherwise)";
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
