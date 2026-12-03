{
  description = "ZariShell: a themeable Quickshell desktop shell and greetd greeter";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
      shellRevision = self.shortRev or (self.dirtyShortRev or null);
      packagesFor = pkgs: pkgs.callPackage ./nix/packages.nix { inherit shellRevision; };
    in
    {
      packages = forAll (pkgs:
        let zs = packagesFor pkgs;
        in {
          inherit (zs) shell greeter screenshot-region;
          default = zs.shell;
        });

      checks = forAll (pkgs: {
        inherit (self.packages.${pkgs.stdenv.hostPlatform.system}) shell greeter screenshot-region;
      });

      homeManagerModules.default = { lib, pkgs, ... }: {
        imports = [ ./nix/hm-module.nix ];
        programs.zarishell.package = lib.mkDefault (packagesFor pkgs).shell;
      };
      homeManagerModules.zarishell = self.homeManagerModules.default;
      nixosModules.default = import ./nix/nixos-module.nix;
      nixosModules.greeter = self.nixosModules.default;
    };
}
