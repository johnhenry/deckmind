{
  description = "DeckMind: a handheld AI operations terminal";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAll (pkgs: rec {
        deckmind = pkgs.callPackage ./nix/package.nix { };
        default = deckmind;
      });

      nixosModules = rec {
        deckmind = ./nix/module.nix;
        default = deckmind;
      };

      devShells = forAll (pkgs: {
        default = pkgs.mkShell {
          inputsFrom = [ self.packages.${pkgs.stdenv.hostPlatform.system}.deckmind ];
          packages = [ pkgs.cargo-tauri pkgs.clippy pkgs.rustfmt ];
        };
      });

      checks = forAll (pkgs: {
        package = self.packages.${pkgs.stdenv.hostPlatform.system}.deckmind;
        session = pkgs.testers.runNixOSTest ./nix/test.nix;
      });
    };
}
