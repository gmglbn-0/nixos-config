{
  description = "gmglbn_0's NixOS configurations";

  nixConfig = {
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://cache.nixos.org"
      "https://nixos-apple-silicon.cachix.org"
      "https://sonora.cachix.org"
    ];
    trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "nixos-apple-silicon.cachix.org-1:8psDu5SA5dAD7qA0zMy5UT292TxeEPzIz8VVEr2Js20="
      "sonora.cachix.org-1:qbPeDsvZPbwUWHpQS5Oe0bjz5oHAVscHem+MCzwrc9Q="
    ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    helium = {
      url = "github:AlvaroParker/helium-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      };
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    apple-silicon = {
      url = "github:tpwrules/nixos-apple-silicon";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    antigravity-nix.url = "github:jacopone/antigravity-nix";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    kosh = {
      url = "git+https://github.com/fennec-support/kosh.git?submodules=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    kait2en = {
      url = "github:gmglbn-0/nixos-kait2en";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sonora = {
      url = "github:sonorahq/sonora";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ { self, nixpkgs, nixos-hardware, lanzaboote, disko, kosh, ... }:
    with builtins; let
    
      inherit (nixpkgs) lib;

      buildSystem = hostname: system: modules:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            inherit inputs;
          };
          modules = [
            disko.nixosModules.disko
            kosh.nixosModules.default

            ./common/configuration.nix

            ./modules/default.nix

            ./nodes/${hostname}/configuration.nix

            ./nodes/${hostname}/hardware-configuration.nix

            ({ lib, ... }: { networking.hostName = hostname; })

            {
              nixpkgs.overlays = [
                inputs.antigravity-nix.overlays.default
                kosh.overlays.default
                (final: prev: {
                  kosh = prev.kosh.overrideAttrs (old: {
                    passthru = (old.passthru or { }) // {
                      shellPath = "/bin/kosh";
                    };
                  });
                })
              ];
            }
          ] ++ modules;
        };

      hosts = attrNames (readDir ./nodes);

      getHostMeta = hostname: import (./nodes/${hostname}/host-metadata.nix);

      mkHostConfigs = listToAttrs (map (hostname:
        let
          meta = getHostMeta hostname;
          extraModules = [];
        in {
          name = hostname;
          value = buildSystem hostname meta.arch extraModules;
        }
      ) hosts);
    in
    {
      nixosConfigurations = mkHostConfigs;
    };
}
