{ }:
let
  postInstall = ''
    while IFS= read -r f; do
      sed -i 's/additionalArguments:\s*\[/additionalArguments:["--scroll-bounce",/' "$f" || true
    done < <(find "$out" -path "*/resources/app/*.js" -type f -exec grep -l "additionalArguments" {} + 2>/dev/null || true)

    while IFS= read -r f; do
      sed -i 's/"inertialScroll",!1/"inertialScroll",!0/g' "$f" || true
      sed -i -E 's/inertialScroll:typeof ([a-zA-Z0-9_]+)\.inertialScroll<"u"\?\1\.inertialScroll:!1/inertialScroll:typeof \1.inertialScroll<"u"?\1.inertialScroll:!0/g' "$f" || true
      sed -i -E 's/&&![a-zA-Z0-9_]+\.isPhysicalMouseWheel\(\)//g' "$f" || true
    done < <(find "$out" -path "*/resources/app/*.js" -type f -exec grep -l "inertialScroll" {} + 2>/dev/null || true)
  '';
in
{
  inherit postInstall;

  wrap =
    pkg:
    {
      commandLineArgs ? "--scroll-bounce",
      extraPostInstall ? "",
    }:
    (pkg.override { inherit commandLineArgs; }).overrideAttrs (old: {
      postInstall = (old.postInstall or "") + postInstall + extraPostInstall;
    });
}
