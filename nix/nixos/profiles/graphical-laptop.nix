{
  pkgs,
  lib,
  ...
}:
{
  imports = [
    ./graphical-common.nix
    ../modules/sunshine.nix
  ];

  xdg.portal = {
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome
    ];
    config.hyprland = {
      default = [
        "hyprland"
        "gtk"
      ];
      "org.freedesktop.impl.portal.FileChooser" = [ "gnome" ];
    };
  };

  services.displayManager.gdm.enable = true;
  services.displayManager.defaultSession = "hyprland-uwsm";

  systemd.services.display-manager = {
    after = [ "accounts-daemon.service" ];
    wants = [ "accounts-daemon.service" ];
  };

  services.displayManager.sessionPackages = [
    (pkgs.writeTextFile {
      name = "hyprland-uwsm-nvidia-session";
      text = ''
        [Desktop Entry]
        Type=Application
        Name=Hyprland (NVIDIA)
        Comment=uwsm-wrapped Hyprland rendering on the dGPU (reverse-PRIME)
        Exec=${pkgs.uwsm}/bin/uwsm start -e -D Hyprland hyprland-nvidia.desktop
        TryExec=${pkgs.uwsm}/bin/uwsm
        DesktopNames=Hyprland
        WaylandSession=true
        Keywords=tiling;wayland;compositor;nvidia;
      '';
      destination = "/share/wayland-sessions/hyprland-uwsm-nvidia.desktop";
    } // { providedSessions = [ "hyprland-uwsm-nvidia" ]; })
  ];

  services.desktopManager.gnome.enable = true;

  programs.seahorse.enable = true;

  programs.ssh.askPassword = lib.mkForce "${pkgs.seahorse}/libexec/seahorse/ssh-askpass";

  services.printing.enable = true;

  services.power-profiles-daemon.enable = false;
  services.tlp.enable = true;
  services.tlp.settings.START_CHARGE_THRESH_BAT0 = 85;

  boot.kernelParams = [
    "pcie_aspm.policy=powersave"
  ];

  boot.extraModprobeConfig = ''
    options snd_hda_intel power_save=1
  '';

  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="pci", TEST=="power/control", ATTR{power/control}="auto"
  '';

  boot.kernel.sysctl = {
    "kernel.nmi_watchdog" = 0;
    "net.core.default_qdisc" = "fq";
    "net.ipv4.tcp_congestion_control" = "bbr";
    "net.ipv4.tcp_fastopen" = 3;
    "vm.dirty_writeback_centisecs" = 1500;
  };

  systemd.services.NetworkManager-wait-online.enable = false;

  services.logind.settings.Login.HandleLidSwitch = "suspend";

  environment.systemPackages = with pkgs; [
    lm_sensors
    nvtop
    seahorse
  ];

  security.pam.services = {
    sudo.nodelay = true;

    gdm.enableGnomeKeyring = true;
    hyprlock.enableGnomeKeyring = true;
  };
}
