{
  pkgs,
  flakeHost,
  nestedInNixOS ? false,
  vscode-server,
  ...
}:
let
  vscodeConfig = import ./vscode-config.nix {
    inherit
      pkgs
      flakeHost
      nestedInNixOS
      ;
  };
  scrollBounce = import ../lib/scroll-bounce.nix { };
in
{
  imports = [ "${vscode-server}/modules/vscode-server/home.nix" ];

  services.vscode-server = {
    enable = true;
    enableFHS = true;
    nodejsPackage = pkgs.nodejs_24;
    installPath = [
      "$HOME/.vscode-server"
      "$HOME/.code-server"
      "$HOME/.cursor-server"
      "$HOME/.antigravity-ide-server"
    ];
  };

  home.packages = vscodeConfig.sharedPackages;

  programs.vscode = {
    enable = true;
    package = scrollBounce.wrap pkgs.vscode { };

    profiles.default = {
      userSettings = vscodeConfig.sharedSettings;
      extensions = vscodeConfig.sharedExtensions;
    };
  };
}
