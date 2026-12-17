final: prev: {
  thechat = final.callPackage ./pkgs/thechat/package.nix {
    inherit (prev) mattermost;
    templates = ./templates;
  };
}
