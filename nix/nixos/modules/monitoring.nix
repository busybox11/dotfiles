{
  config,
  lib,
  pkgs,
  ...
}:
let
  secrets = import ../../../secrets/secrets.nix;
  yaml = pkgs.formats.yaml { };

  mkConfig =
    scrapeInterval:
    let
      raw = yaml.generate "vmagent-${scrapeInterval}.yaml" {
        global.scrape_interval = scrapeInterval;
        scrape_configs = [
          {
            job_name = config.networking.hostName;
            static_configs = [
              {
                targets = [ "127.0.0.1:9100" ];
                labels.hostname = config.networking.hostName;
              }
            ];
          }
        ];
      };
    in
    pkgs.runCommand "vmagent-${scrapeInterval}-checked.yaml"
      {
        nativeBuildInputs = [ config.services.vmagent.package ];
      }
      ''
        ${lib.getExe' config.services.vmagent.package "vmagent"} -promscrape.config=${raw} -promscrape.config.dryRun
        ln -s ${raw} $out
      '';

  acConfig = mkConfig "15s";
  batConfig = mkConfig "60s";
in
{
  services.prometheus.exporters.node = {
    enable = true;
    enabledCollectors = [
      "systemd"
      "processes"
      "cpu"
      "meminfo"
      "hwmon"
      "powersupplyclass"
      "thermal_zone"
      "cpufreq"
    ];
    port = 9100;
  };

  services.vmagent = {
    enable = true;
    remoteWrite.url = secrets.prometheusRemoteUrl;
    prometheusConfig = { };

    extraArgs = [
      "-remoteWrite.tmpDataPath=/var/lib/vmagent-buffer"
      "-remoteWrite.maxDiskUsagePerURL=1GB"
      "-promscrape.config=/run/vmagent-promscrape.yaml"
    ];
  };

  systemd.services.vmagent = {
    requires = [ "vmagent-power-config.service" ];
    after = [ "vmagent-power-config.service" ];
    serviceConfig = {
      StateDirectory = "vmagent-buffer";
      ReadWritePaths = [ "/var/lib/vmagent-buffer" ];
    };
  };

  systemd.services.vmagent-power-config = {
    description = "Select vmagent scrape interval by power source";
    wantedBy = [ "multi-user.target" ];
    before = [ "vmagent.service" ];
    serviceConfig = {
      Type = "oneshot";
      SyslogIdentifier = "vmagent-power-config";
    };
    script = ''
      has_bat=0
      for bat in /sys/class/power_supply/BAT*; do
        [ -e "$bat" ] && has_bat=1
      done

      ac_online=0
      for psy in /sys/class/power_supply/*; do
        [ -r "$psy/type" ] || continue
        if [ "$(cat "$psy/type" 2>/dev/null)" = "Mains" ] && [ "$(cat "$psy/online" 2>/dev/null)" = "1" ]; then
          ac_online=1
        fi
      done

      target="${acConfig}"
      if [ "$has_bat" = "1" ] && [ "$ac_online" = "0" ]; then
        target="${batConfig}"
      fi

      ${pkgs.coreutils}/bin/ln -sfn "$target" /run/vmagent-promscrape.yaml

      if ${config.systemd.package}/bin/systemctl is-active --quiet vmagent.service; then
        ${config.systemd.package}/bin/systemctl kill -s HUP vmagent.service || true
      fi
    '';
  };

  services.udev.extraRules = ''
    ACTION=="change", SUBSYSTEM=="power_supply", ATTRS{type}=="Mains", TAG+="systemd", ENV{SYSTEMD_WANTS}+="vmagent-power-config.service"
  '';
}
