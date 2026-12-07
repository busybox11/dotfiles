{
  hostName,
  username,
  dotfilesPath,
  homeDirectory,
  hmExtraModules ? [ ],
  monitoring ? false,
}:
{
  self,
  local,
  pkgs,
  lib,
  zen-browser,
  helium-browser,
  vscode-server,
  twintail-nix,
  grok-bot,
  llm-agents,
  hyprscreenshot,
  hmFlake,
  machine,
  ...
}:
{
  imports = [
    ../modules/fonts.nix
    ../modules/btop.nix
    (import ../modules/superbird.nix username)
    (import ../modules/docker.nix username)
  ]
  ++ lib.optional monitoring ../modules/monitoring.nix;

  services.fwupd.enable = true;

  networking.hostName = hostName;

  users.users.${username} = {
    isNormalUser = true;
    home = homeDirectory;
    linger = lib.mkIf ((machine.hmProfile or "common") == "common") (lib.mkDefault true);
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "audio"
      "i2c"
    ];
  };

  services.flatpak.enable = true;
  xdg.portal.enable = true;
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

  programs.nix-ld.enable = true;

  programs.nh = {
    enable = true;
    flake = dotfilesPath;
    clean = {
      enable = true;
      extraArgs = "--keep-since 7d --keep 5";
    };
  };

  # nh.clean replaces nix.gc; keep only one to avoid conflict
  nix.gc.automatic = lib.mkForce false;

  programs.steam.enable = true;

  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.backupFileExtension = "hmbak-${toString self.lastModified}";

  home-manager.extraSpecialArgs = {
    inherit
      local
      self
      username
      homeDirectory
      dotfilesPath
      zen-browser
      helium-browser
      vscode-server
      twintail-nix
      grok-bot
      llm-agents
      hyprscreenshot
      hmFlake
      machine
      ;
    flakeHost = hostName;
    nestedInNixOS = true;
  };

  home-manager.users.${username} = {
    imports = [
      ../../hm/default.nix
      ../../hm/from-flake-local.nix
    ]
    ++ hmExtraModules;
    home.packages = [ pkgs.home-manager ];
  };
}
