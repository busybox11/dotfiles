{
  pkgs,
  lib,
  nestedInNixOS ? false,
  ...
}:
{
  imports = [
    (import ../../common/nix-settings.nix { isHM = true; })
    ../modules
  ];

  nix.package = lib.mkIf (!nestedInNixOS) pkgs.lix;
}
