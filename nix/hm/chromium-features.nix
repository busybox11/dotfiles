rec {
  features = "ElasticOverscroll,OverscrollEffectOnNonRootScrollers,TouchpadOverscrollHistoryNavigation";
  flag = "--enable-features=${features}";
  passwordStoreFlag = "--password-store=gnome-libsecret";
  flags = [
    flag
    passwordStoreFlag
  ];

  # session env is notably ignored by CEF (Spotify)
  wrap =
    pkgs: pkg:
    pkgs.symlinkJoin {
      inherit (pkg) name pname version;
      paths = [ pkg ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/${pkg.meta.mainProgram} \
          --add-flags ${pkgs.lib.escapeShellArg flag} \
          --add-flags ${pkgs.lib.escapeShellArg passwordStoreFlag} \
          --add-flags "--scroll-bounce" \
          --set ELECTRON_ENABLE_FEATURES ${pkgs.lib.escapeShellArg features}
      '';
      meta = pkg.meta;
    };
}
