{
  config,
  pkgs,
  lib,
  llm-agents,
  ...
}:
let
  cfg = config.programs.t3code;
  antigravityCli = llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-cli;
  t3Upstream = llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.t3code;
  t3Base = t3Upstream.override {
    providerPackages = [
      pkgs.git
      pkgs.gh
      pkgs.opencode
      pkgs.cursor-cli
      antigravityCli
    ];
  };
  wrappedPackage = pkgs.symlinkJoin {
    name = "t3code-${t3Base.version}";
    inherit (t3Base) pname version;
    paths = [ t3Base ] ++ lib.optional cfg.withDesktop t3Base.desktop;
    nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
    postBuild = ''
      rm -f "$out/bin/t3"
      makeWrapper "${t3Base}/bin/t3" "$out/bin/t3" \
        --set-default T3CODE_CLOUDFLARED_PATH ${lib.escapeShellArg (lib.getExe pkgs.cloudflared)}
    ''
    + lib.optionalString cfg.withDesktop ''
      rm -f "$out/bin/t3code-desktop"
      makeWrapper "${t3Base.desktop}/bin/t3code-desktop" "$out/bin/t3code-desktop" \
        --set-default T3CODE_CLOUDFLARED_PATH ${lib.escapeShellArg (lib.getExe pkgs.cloudflared)} \
        --set T3CODE_DESKTOP_LAUNCHER_PATH "$out/bin/t3code-desktop" \
        --inherit-argv0${lib.optionalString pkgs.stdenv.hostPlatform.isLinux " --add-flags --password-store=gnome-libsecret"}
    '';
    meta = t3Base.meta // lib.optionalAttrs cfg.withDesktop { mainProgram = "t3code-desktop"; };
  };
in
{
  options.programs.t3code.withDesktop = lib.mkEnableOption "T3 Code desktop GUI alongside the t3 CLI/server";

  config.programs.t3code = {
    enable = true;
    package = lib.mkDefault wrappedPackage;
    # Run the headless `t3 serve` daemon automatically on non-desktop hosts (servers).
    server.enable = lib.mkDefault (!cfg.withDesktop);
    userSettings = {
      providerInstances = {
        opencode = {
          driver = "opencode";
          enabled = true;
          config.binaryPath = lib.getExe pkgs.opencode;
        };
        antigravity = {
          driver = "antigravity";
          enabled = true;
          config.binaryPath = lib.getExe antigravityCli;
        };
      };
    };
  };
}
