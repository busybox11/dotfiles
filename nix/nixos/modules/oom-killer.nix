{
  lib,
  pkgs,
  ...
}:

{
  boot.kernel.sysctl."vm.swappiness" = 100;

  systemd.oomd.enable = false;

  services.earlyoom = {
    enable = true;

    freeMemThreshold = 10;
    freeMemKillThreshold = 5;

    freeSwapThreshold = 100;
    freeSwapKillThreshold = 100;

    reportInterval = 3600;

    enableNotifications = lib.mkDefault true;

    killHook = pkgs.writeShellScript "earlyoom-kill-hook" ''
      ${pkgs.util-linux}/bin/logger -t oom-killer -- \
        "killed pid $EARLYOOM_PID (uid $EARLYOOM_UID) comm='$EARLYOOM_NAME' cmd='$EARLYOOM_CMDLINE'"
    '';

    extraArgs = [
      "--prefer"
      "^(Isolated Web Co|WebExtensions|\\.zen-twilight-w|zen|firefox|helium|chrome|chromium|cursor|electron|next-server)"

      "--avoid"
      "^(systemd|sshd|kwin_wayland|gnome-shell|Xwayland|Xorg|\\.Hyprland-wrapp)"
    ];
  };

  systemd.services.earlyoom.serviceConfig = {
    OOMScoreAdjust = -1000;
    Nice = -20;
  };
}
