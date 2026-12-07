# Plasma Baloo: filename index for media + projects, no content extract.
# contrib/build/tests: only immediate project subdirs (not loose top-level files).
# New checkouts under those three roots are picked up on the next HM activation.
{
  lib,
  pkgs,
  config,
  ...
}:

let
  isLinux = pkgs.stdenv.hostPlatform.isLinux;
  home = config.home.homeDirectory;
  kwriteconfig6 = lib.getExe' pkgs.kdePackages.kconfig "kwriteconfig6";
  balooctl = lib.getExe' pkgs.kdePackages.baloo "balooctl6";

  # Indexed in full (tree under each root).
  staticFolders = [
    "Desktop"
    "Documents"
    "Downloads"
    "Music"
    "Pictures"
    "Videos"
    "notes"
    "dev"
    "work"
  ];

  # Only immediate child directories are added as include roots.
  projectForestRoots = [
    "contrib"
    "build"
    "tests"
  ];

  # Appended on top of Baloo's built-in exclude filters (do not replace the list).
  extraFilters = [
    "*.AppImage"
    "*.AppImage.zsync"
    "*.iso"
    "*.dmg"
    "target"
    "result"
    "dist"
    "out"
    ".next"
    ".turbo"
    ".parcel-cache"
    ".direnv"
    ".devenv"
    "vendor"
  ];
in
{
  home.activation.balooConfig = lib.mkIf isLinux (
    lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      folders=()
      for d in ${lib.escapeShellArgs staticFolders}; do
        folders+=("${home}/$d")
      done
      for root in ${lib.escapeShellArgs projectForestRoots}; do
        base="${home}/$root"
        mkdir -p "$base"
        for child in "$base"/*; do
          [ -d "$child" ] || continue
          folders+=("$child")
        done
      done

      folders_csv=""
      for f in "''${folders[@]}"; do
        [ -n "$folders_csv" ] && folders_csv+=","
        folders_csv+="$f/"
      done

      run ${kwriteconfig6} --file baloofilerc --group "Basic Settings" --key Indexing-Enabled true
      run ${kwriteconfig6} --file baloofilerc --group General --key "only basic indexing" true
      run ${kwriteconfig6} --file baloofilerc --group General --key "index hidden folders" false
      run ${kwriteconfig6} --file baloofilerc --group General --key 'folders[$e]' "$folders_csv"

      for f in ${lib.escapeShellArgs extraFilters}; do
        run ${balooctl} config add excludeFilters "$f" >/dev/null 2>&1 || true
      done

      run systemctl --user try-restart kde-baloo.service >/dev/null 2>&1 || true
    ''
  );
}
