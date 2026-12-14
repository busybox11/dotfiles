{ lib, pkgs, ... }:
{
  imports = [
    (import ../../common/nix-settings.nix { isHM = false; })
    ../modules/tailscale.nix
    ../modules/oom-killer.nix
  ];

  nixpkgs.overlays = [
    (final: prev: {
      inherit (prev.lixPackageSets.stable)
        nixpkgs-review
        nix-eval-jobs
        nix-fast-build
        colmena
        ;
    })

    # cardwire 0.12.3 links against sqlite3, but its nixpkgs buildInputs omit
    # sqlite. Fixed upstream in nixpkgs master; drop this once the input is
    # bumped past that commit.
    (final: prev: {
      cardwire = prev.cardwire.overrideAttrs (old: {
        buildInputs = (old.buildInputs or [ ]) ++ [ final.sqlite ];
      });
    })
  ];
  nix.package = pkgs.lixPackageSets.stable.lix;

  time.timeZone = lib.mkDefault "Europe/Paris";
  i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";

  i18n.extraLocaleSettings = lib.mkDefault {
    LC_ADDRESS = "fr_FR.UTF-8";
    LC_IDENTIFICATION = "fr_FR.UTF-8";
    LC_MEASUREMENT = "fr_FR.UTF-8";
    LC_MONETARY = "fr_FR.UTF-8";
    LC_NAME = "fr_FR.UTF-8";
    LC_NUMERIC = "fr_FR.UTF-8";
    LC_PAPER = "fr_FR.UTF-8";
    LC_TELEPHONE = "fr_FR.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  programs.git.enable = true;

  environment.systemPackages = with pkgs; [
    vim
    coreutils
    killall
    pciutils
    usbutils
    neovim
    wget
    htop
    tree
    tmux
    wol
    fastfetch
    hyfetch
    ncurses
    xeyes
    ghostty.terminfo
    kitty.terminfo
    just
    git-crypt
    jq
    ripgrep
    fd
    fzf
    bat
  ];

  # Prebuilt nix-index DB + comma wrapper (don't also put comma in systemPackages)
  programs.nix-index-database.comma.enable = true;

  environment.enableAllTerminfo = false;

  programs.zsh.enable = true;
  users.defaultUserShell = pkgs.zsh;

  services.openssh.enable = lib.mkDefault true;

  services.openssh.settings.PermitRootLogin = lib.mkDefault "prohibit-password";

  boot.supportedFilesystems = [ "ntfs" ];

  boot.kernel.sysctl = {
    "vm.max_map_count" = 262144;
    "vm.vfs_cache_pressure" = 50;
    "vm.dirty_ratio" = 10;
    "vm.dirty_background_ratio" = 5;
  };

  services.fstrim.enable = true;

  # Expose RAPL energy counters to unprivileged users (e.g. Quickshell Power monitor)
  services.udev.extraRules = ''
    SUBSYSTEM=="powercap", KERNEL=="intel-rapl:*", ACTION=="add|change", RUN+="${pkgs.coreutils}/bin/chmod 0444 /sys%p/energy_uj"
  '';

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

}
