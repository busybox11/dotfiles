{
  isHM,
}:
let
  nixSettings = {
    nix.settings = {
      substituters = [
        "https://cache.nixos.org"
        "https://cache.nixos-cuda.org"
        "https://cache.numtide.com"
        "https://hyprland.cachix.org"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      ];
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [ "root" "@wheel" ];
    };
  };
in
if isHM then
  nixSettings
else
  nixSettings
  // {
    nixpkgs.config.allowUnfree = true;
  }
