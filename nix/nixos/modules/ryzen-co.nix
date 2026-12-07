{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.ryzen-co;
  # MP1 SMU: 0x100000 - mV (20-bit two's complement)
  coEnc = mv: "0x" + (lib.toHexString (1048576 + mv));

  applyScript = pkgs.writeShellScriptBin "ryzen-co-apply" ''
    set -euo pipefail
    exec 9>/run/ryzen-co.lock
    ${pkgs.util-linux}/bin/flock -w 5 9
    ${pkgs.ryzenadj}/bin/ryzenadj --set-coall=${coEnc cfg.curveOptimizerMv}
    echo "ryzen-co: CO=${toString cfg.curveOptimizerMv}mV applied"
  '';
in
{
  options.services.ryzen-co = {
    enable = lib.mkEnableOption "Ryzen Curve Optimizer (ryzen_smu + ryzenadj)";

    curveOptimizerMv = lib.mkOption {
      type = lib.types.int;
      default = -20;
      description = "All-core CO offset in mV (negative = undervolt). Resets on reboot.";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.ryzen-co = {
      description = "Apply Ryzen Curve Optimizer";
      documentation = [ "man:ryzenadj(1)" ];
      wantedBy = [
        "multi-user.target"
        "suspend.target"
        "hibernate.target"
        "hybrid-sleep.target"
        "suspend-then-hibernate.target"
      ];
      after = [
        "multi-user.target"
        "systemd-modules-load.service"
        "suspend.target"
        "hibernate.target"
        "hybrid-sleep.target"
        "suspend-then-hibernate.target"
      ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${applyScript}/bin/ryzen-co-apply";
        ExecStartPre = "${pkgs.coreutils}/bin/sleep 5";
        SyslogIdentifier = "ryzen-co";
      };
    };

    services.udev.extraRules = ''
      ACTION=="change", SUBSYSTEM=="power_supply", ATTRS{type}=="Mains", TAG+="systemd", ENV{SYSTEMD_WANTS}+="ryzen-co.service"
    '';
  };
}
