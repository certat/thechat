{ pkgs }:
let
  # Copied into the file store on every start; the server installs them from there.
  plugins = pkgs.linkFarm "thechat-plugins" [
    {
      name = "share/thechat/plugins/mattermost-plugin-boards.tar.gz";
      path = pkgs.callPackage (import ../versions.nix).boardsPlugin { };
    }
  ];
in
pkgs.buildEnv {
  name = "thechat-image";
  paths = with pkgs; [
    thechat
    plugins
    bashInteractive
    coreutils
    gnugrep
    gnused
    gnutar
    gzip
    jq
    cacert
    tzdata
    dockerTools.fakeNss
  ];
}
