{
  pkgs,
  lib,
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
  };
  scrollBounce = import ../lib/scroll-bounce.nix { };
  cursorBase = scrollBounce.wrap pkgs.code-cursor { };
in
{
  home.packages = vscodeConfig.sharedPackages;

  programs.cursor = {
    enable = true;
    # https://forum.cursor.com/t/cursors-sandbox-unable-to-run-any-command-missing-zsh-mount-in-sandbox/159727/5
    package = pkgs.symlinkJoin {
      inherit (cursorBase) name pname version;
      paths = [ cursorBase ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        rm -f $out/bin/${cursorBase.meta.mainProgram}
        makeWrapper ${lib.getExe cursorBase} $out/bin/${cursorBase.meta.mainProgram} \
          --set SHELL ${lib.getExe pkgs.zsh}
      '';
      meta = cursorBase.meta;
    };

    profiles.default = {
      userSettings = vscodeConfig.sharedSettings;
      extensions = vscodeConfig.sharedExtensions;
    };
  };
}
