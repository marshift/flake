{
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux isAarch64;
in
lib.modules.mkIf osConfig.swamp.development.android.enable {
  home.packages = [
    pkgs.android-tools
  ]
  ++ lib.lists.optional (isLinux && !isAarch64) pkgs.android-studio;
}
