{
  description = "TheChat -- chat server and webapp";

  # Must be nixos-26.05+
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);

      pkgsFor =
        system: extraOverlays:
        import nixpkgs {
          inherit system;
          overlays = [ self.overlays.default ] ++ extraOverlays;
        };
    in
    {
      overlays = {
        default = import ./overlay.nix;
        # Apply after `default` to run upstream's module and VM test against TheChat.
        replaceMattermost = final: _: { mattermost = final.thechat; };
      };

      packages = forAllSystems (
        system:
        let
          pkgs = pkgsFor system [ ];
        in
        {
          inherit (pkgs) thechat;
          default = pkgs.thechat;
          thechat-unbranded = pkgs.thechat.override { rebrand = false; };
          thechat-source = pkgs.thechat.passthru.rebrandedSrc;
          image = import ./build/configuration.nix { inherit pkgs; };

          devTools = pkgs.buildEnv {
            name = "thechat-dev-tools";
            paths = with pkgs; [
              bashInteractive
              jq
              coreutils
              gnugrep
              gnused
              python3
              gitMinimal
            ];
          };
        }
      );

      checks = forAllSystems (
        system:
        let
          pkgs = pkgsFor system [ ];
          pkgsReplaced = pkgsFor system [ self.overlays.replaceMattermost ];
        in
        {
          rebranded-source = pkgs.thechat.passthru.rebrandedSrc;
          thechat = pkgs.thechat;
          vm-test = pkgsReplaced.nixosTests.mattermost;
        }
      );

      nixosModules.default = import ./nixos/module.nix;

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              jq
              librsvg
              nixfmt-rfc-style
              shellcheck
            ];
          };
        }
      );
    };
}
