{ config, lib, pkgs, flakeHost, ... }:
{
  config = lib.mkIf (flakeHost == "chaeri") {
    services.easyeffects = {
      enable = true;
      preset = "";
      extraPresets = {
        "ROG G14" = {
          output = (builtins.fromJSON (builtins.readFile ./easyeffects-presets/rog-g14.json)).output;
        };
        "Advanced Auto Gain" = {
          output = (builtins.fromJSON (builtins.readFile ./easyeffects-presets/advanced-auto-gain.json)).output;
        };
        "Blank" = {
          output = {
            blocklist = [ ];
            plugins_order = [ ];
          };
        };
      };
    };

    xdg.dataFile."easyeffects/autoload/output/alsa_output.pci-0000_65_00.6.analog-stereo:analog-output-speaker.json".text = builtins.toJSON {
      device = "alsa_output.pci-0000_65_00.6.analog-stereo";
      device-description = "Ryzen HD Audio Controller Analog Stereo";
      device-profile = "analog-output-speaker";
      preset-name = "ROG G14";
    };
    xdg.dataFile."easyeffects/autoload/output/alsa_output.pci-0000_65_00.6.analog-stereo:analog-output-headphones.json".text = builtins.toJSON {
      device = "alsa_output.pci-0000_65_00.6.analog-stereo";
      device-description = "Ryzen HD Audio Controller Analog Stereo";
      device-profile = "analog-output-headphones";
      preset-name = "Blank";
    };
  };
}
