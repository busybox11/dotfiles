{
  pkgs,
  twintail-nix,
  ...
}:
{
  home.packages = [
    twintail-nix.packages.${pkgs.stdenv.hostPlatform.system}.twintaillauncher
    pkgs.gamescope

    pkgs.tetrio-desktop

    pkgs.prismlauncher
  ];
}
