{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../chromium-features.nix)
    features
    flag
    passwordStoreFlag
    flags
    wrap
    ;
  kwriteconfig6 = lib.getExe' pkgs.kdePackages.kconfig "kwriteconfig6";
in
{
  programs.firefox.enable = true;
  programs.firefox.configPath = "${config.xdg.configHome}/mozilla/firefox";

  programs.firefox.policies = {
    Preferences = {
      "media.ffmpeg.vaapi.enabled" = true;
      "media.hardware-video-decoding.force-enabled" = true;
      "media.ffmpeg.vaapi.force-surface-zero-copy" = true;
      "browser.sessionstore.interval" = 60000;
      "widget.dmabuf.force-enabled" = true;
    };
  };

  programs.google-chrome.enable = true;
  programs.google-chrome.commandLineArgs = flags;

  programs.obsidian.enable = true;
  programs.obsidian.package = pkgs.obsidian.override {
    commandLineArgs = "${flag} ${passwordStoreFlag}";
  };

  home.sessionVariables.ELECTRON_ENABLE_FEATURES = features;

  # Keep gnome-keyring as the sole org.freedesktop.secrets provider across Hyprland and Plasma 6.
  home.activation.kwalletConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${kwriteconfig6} --file kwalletrc --group "org.freedesktop.secrets" --key apiEnabled false
    run ${kwriteconfig6} --file kwalletrc --group Wallet --key "First Use" false
  '';

  home.packages = [
    (wrap pkgs pkgs.spotify)
    pkgs.moonlight-qt
  ];
}
