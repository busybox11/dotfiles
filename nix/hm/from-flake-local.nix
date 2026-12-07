{
  local,
  flakeHost,
  lib,
  ...
}:
let
  hostLocal = (local.hosts or { }).${flakeHost} or { };
  localGhostty = local.programs.ghostty or { };
  hostGhostty = hostLocal.programs.ghostty or { };
  ghosttySettings = lib.mkMerge [
    (localGhostty.settings or { })
    (hostGhostty.settings or { })
  ];
in
{
  appearance = lib.mkMerge [
    {
      matugen.enable = lib.mkDefault true;
      wallpaper = lib.mkDefault "wallpapers/d308f42fb9554fb536f4ec55e1ea1358-dithered.png";
    }
    (lib.mkDefault (local.appearance or { }))
    (hostLocal.appearance or { })
  ];

  programs.ghostty.settings = lib.mkIf (ghosttySettings != { }) ghosttySettings;
}
