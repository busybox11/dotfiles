{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.ryzen-co;

  # MP1 SMU margin encoding: 0x100000 - mV (20-bit two's complement)
  coEnc =
    mv:
    "0x" + (lib.toHexString (1048576 + mv));

  applyScript = pkgs.writeShellScriptBin "ryzen-co-apply" ''
    set -euo pipefail

    exec 9>/run/ryzen-co.lock
    ${pkgs.util-linux}/bin/flock -w 5 9

    adj="${pkgs.ryzenadj}/bin/ryzenadj"

    $adj --set-coall=${coEnc cfg.curveOptimizerMv}

    ${lib.optionalString (
      cfg.igpuCurveOptimizerMv != 0
    ) "$adj --set-cogfx=${coEnc cfg.igpuCurveOptimizerMv}"}

    state=co-only

    ${lib.optionalString cfg.applyPowerLimits ''
      ac=0
      for f in /sys/class/power_supply/A*/online; do
        [ -e "$f" ] || continue
        [ "$(cat "$f")" = "1" ] && ac=1
      done

      if [ "$ac" = 1 ]; then
        $adj --stapm-limit=${toString cfg.ac.stapm} \
             --fast-limit=${toString cfg.ac.fast} \
             --slow-limit=${toString cfg.ac.slow}
        state=ac
      else
        ${lib.optionalString cfg.battery.powerSaving "$adj --power-saving"}
        $adj --stapm-limit=${toString cfg.battery.stapm} \
             --fast-limit=${toString cfg.battery.fast} \
             --slow-limit=${toString cfg.battery.slow}
        state=battery
      fi
    ''}

    echo "ryzen-co: CO=${toString cfg.curveOptimizerMv}mV, ''${state} applied"
  '';
in
{
  options.services.ryzen-co = {
    enable = lib.mkEnableOption "Ryzen Curve Optimizer + power profile management (needs ryzen_smu module and ryzenadj)";

    curveOptimizerMv = lib.mkOption {
      type = lib.types.int;
      default = -20;
      description = ''
        All-core Curve Optimizer offset in mV, applied at boot through the SMU.
        Negative = undervolt. Non-persistent by design: resets on reboot, so an
        unstable value always self-heals. Strix Point accepts all-core only.
      '';
    };

    igpuCurveOptimizerMv = lib.mkOption {
      type = lib.types.int;
      default = 0;
      description = "iGPU Curve Optimizer offset in mV. 0 = leave untouched.";
    };

    applyPowerLimits = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Apply battery/AC STAPM/PPT limits. Disable when another service owns them
        (e.g. chaeri power-profiles).
      '';
    };

    battery = {
      stapm = lib.mkOption {
        type = lib.types.int;
        default = 7000;
        description = "STAPM limit in mW on battery.";
      };
      fast = lib.mkOption {
        type = lib.types.int;
        default = 10000;
        description = "PPT fast limit in mW on battery.";
      };
      slow = lib.mkOption {
        type = lib.types.int;
        default = 7000;
        description = "PPT slow limit in mW on battery.";
      };
      powerSaving = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Apply ryzenadj --power-saving on battery.";
      };
    };

    ac = {
      stapm = lib.mkOption {
        type = lib.types.int;
        default = 45000;
        description = "STAPM limit in mW on AC.";
      };
      fast = lib.mkOption {
        type = lib.types.int;
        default = 70000;
        description = "PPT fast limit in mW on AC.";
      };
      slow = lib.mkOption {
        type = lib.types.int;
        default = 65000;
        description = "PPT slow limit in mW on AC.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.ryzen-co = {
      description = "Apply Ryzen Curve Optimizer and power limits";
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

    # Re-apply on AC plug/unplug (Mains only, never on battery % ticks) in case EC/BIOS resets SMU CO.
    services.udev.extraRules = ''
      ACTION=="change", SUBSYSTEM=="power_supply", ATTRS{type}=="Mains", TAG+="systemd", ENV{SYSTEMD_WANTS}+="ryzen-co.service"
    '';
  };
}
