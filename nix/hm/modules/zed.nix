{
  pkgs,
  lib,
  dotfilesPath,
  flakeHost,
  nestedInNixOS ? false,
  ...
}:
let
  vscodeConfig = import ./vscode-config.nix {
    inherit
      pkgs
      flakeHost
      nestedInNixOS
      ;
    flakeRoot = dotfilesPath;
  };
in
{
  programs.zed-editor = {
    enable = true;
    installRemoteServer = true;
    extraPackages = vscodeConfig.sharedPackages ++ [
      pkgs.nixd
      pkgs.nixfmt
    ];

    extensions = [
      "catppuccin-icons"
      "nix"
      "biome"
      "oxc"
      "dockerfile"
    ];

    userSettings = {
      base_keymap = "VSCode";
      proxy = "";

      ui_font_size = 16;
      buffer_font_size = 15;
      buffer_font_family = "Cascadia Code NF";
      buffer_font_fallbacks = [
        "Google Sans Code NF"
        "Droid Sans Mono"
        "monospace"
      ];
      buffer_line_height = {
        custom = 1.45;
      };

      theme = {
        mode = "system";
        light = "One Light";
        dark = "Matugen Dark";
      };
      icon_theme = "Catppuccin Mocha";

      project_panel = {
        dock = "left";
      };
      window_title_format = "\${projectName}\${separator}\${fileName}";

      terminal = {
        font_size = 14.0;
        font_family = "CaskaydiaCove NF";
        font_fallbacks = [
          "Cascadia Code NF"
          "Google Sans Code NF"
          "Droid Sans Mono"
          "monospace"
        ];
        blinking = "on";
      };

      git = {
        inline_blame = {
          enabled = true;
        };
      };

      preview_tabs = {
        enabled = false;
        enable_preview_from_file_finder = true;
        enable_keep_preview_on_code_navigation = true;
      };

      sticky_scroll = {
        enabled = true;
      };
      gutter = {
        folds = true;
      };
      minimap = {
        show = "always";
      };
      hover_popover_delay = 800;
      confirm_quit = true;
      colorize_brackets = true;
      format_on_save = "on";
      tab_size = 2;

      agent_servers = {
        antigravity-acp = {
          type = "registry";
        };
        cursor = {
          type = "registry";
        };
      };

      languages = {
        Nix = {
          language_servers = [
            "nixd"
            "!nil"
          ];
          formatter = {
            external = {
              command = lib.getExe pkgs.nixfmt;
            };
          };
        };
      };

      lsp = {
        nixd = {
          binary = {
            path = lib.getExe pkgs.nixd;
          };
          initialization_options = {
            formatting = {
              command = [ (lib.getExe pkgs.nixfmt) ];
            };
          };
          settings = vscodeConfig.nixdServerSettings;
        };
      };
    };
  };
}
