{ pkgs, ... }:
let
  inherit (import ../chromium-features.nix) wrap;
in
{
  home.packages = [ (wrap pkgs pkgs.cider-2) ];
}
