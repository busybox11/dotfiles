{ grok-bot, pkgs, ... }:

{
  home.packages = [
    grok-bot.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
