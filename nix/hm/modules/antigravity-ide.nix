{
  config,
  lib,
  pkgs,
  flakeHost,
  nestedInNixOS ? false,
  hmFlake,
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

  syncExtensionsPy = ../scripts/sync-antigravity-ide-extensions.py;
  updateChecksumsPy = ../scripts/update-antigravity-ide-checksums.py;

  syncExtensionsScript = pkgs.writeShellScript "sync-antigravity-ide-extensions" ''
    set -euo pipefail
    extDir="${config.home.homeDirectory}/.antigravity-ide/extensions"
    [ -d "$extDir" ] || exit 0
    ${pkgs.python3}/bin/python3 ${syncExtensionsPy} "$extDir"
  '';
in
{
  # HM antigravity module uses legacy paths; wrap for antigravity-ide.
  imports = [
    (import "${hmFlake}/modules/programs/vscode/mkVscodeModule.nix" {
      modulePath = [
        "programs"
        "antigravity-ide"
      ];
      name = "Antigravity IDE";
      packageName = "antigravity-ide";
      nameShort = "Antigravity IDE";
      dataFolderName = ".antigravity-ide";
      skipVersionCheck = true;
    })
  ];

  home.packages = vscodeConfig.sharedPackages;

  programs.antigravity-ide = {
    enable = true;
    package = scrollBounce.wrap pkgs.antigravity-ide {
      commandLineArgs =
        "--scroll-bounce"
        + lib.optionalString pkgs.stdenv.hostPlatform.isLinux " --password-store=gnome-libsecret";
      extraPostInstall = ''
        while IFS= read -r productJson; do
          ${pkgs.python3}/bin/python3 ${updateChecksumsPy} "$productJson"
        done < <(find "$out" \( -path "*/resources/app/product.json" -o -path "*/Resources/app/product.json" \) -type f 2>/dev/null || true)
      '';
    };

    profiles.default = {
      userSettings = vscodeConfig.sharedSettings;
      extensions = vscodeConfig.sharedExtensions;
    };
  };

  home.activation.syncAntigravityExtensions =
    lib.hm.dag.entryAfter
      [
        "writeBoundary"
        "antigravity-ideProfiles"
        "installMatugenThemeExtension"
      ]
      ''
        ${syncExtensionsScript}
      '';
}
