{ pkgs, ... }:
{
  boot.kernelParams = [
    "consoleblank=300"
    "video=eDP-1:d" # disconnect internal panel; GPU still available for VA-API/GL
  ];

  boot.kernelModules = [ "iTCO_wdt" ];

  systemd.settings.Manager = {
    RuntimeWatchdogSec = "60s";
    RebootWatchdogSec = "10min";
    WatchdogDevice = "/dev/watchdog0";
  };

  zramSwap.enable = true;

  services.earlyoom.enableNotifications = false;

  services.xserver.xkb = {
    layout = "fr";
    variant = "";
  };
  console.keyMap = "fr";

  networking.networkmanager.enable = true;

  networking.networkmanager.ensureProfiles.profiles = {
    ethernet-priority = {
      connection = {
        id = "ethernet-priority";
        type = "ethernet";
        "match-device" = "interface-name:en*";
        autoconnect-priority = 10;
      };
      ipv4 = {
        method = "auto";
        "route-metric" = 100;
      };
      ipv6 = {
        method = "auto";
        "route-metric" = 100;
      };
    };
  };

  services.logind.settings.Login.HandleLidSwitch = "ignore";

  services.tlp.enable = true;
  services.tlp.settings = {
    START_CHARGE_THRESH_BAT0 = 80;
    USB_AUTOSUSPEND = 0;
    WIFI_PWR_ON_AC = "off";
    DISK_SPINDOWN_TIMEOUT_ON_AC = "0";
  };

  environment.systemPackages = with pkgs; [
    lm_sensors
    libva-utils
    waypipe
    xwayland-satellite
    xauth
  ];
  services.openssh.settings.StreamLocalBindMask = "0117";
}
