{
  config,
  dotfilesPath,
  hyprscreenshot,
  pkgs,
  machine ? { },
  ...
}:
{
  home.file.".config/hypr".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/config/hypr";
  home.file.".config/uwsm".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/config/uwsm";

  home.file.".local/share/wayland-sessions/hyprland-nvidia.desktop".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/config/uwsm/hyprland-nvidia.desktop";

  programs.quickshell = {
    enable = true;
  };
  home.file.".config/quickshell".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/config/quickshell";

  home.file."Pictures/Screenshots/.keep".text = "";
  home.packages = [
    pkgs.qt6.qt5compat
    pkgs.wtype
    hyprscreenshot.packages.${pkgs.stdenv.hostPlatform.system}.hyprscreenshot
    pkgs.grim
    pkgs.wl-clipboard
  ];

  home.file."Pictures/wallpapers".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/wallpapers";

  # settings would write into the out-of-store hypr symlink; conf is in-repo.
  services.hypridle.enable = machine.features.hypridle or false;
}
