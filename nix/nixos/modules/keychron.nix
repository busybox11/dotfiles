{ ... }:
{
  services.udev.extraRules = ''
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="3434", MODE="0666"
    SUBSYSTEM=="usb", ATTR{idVendor}=="3434", MODE="0666"
  '';
}
