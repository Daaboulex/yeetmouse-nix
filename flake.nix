{
  description = "YeetMouse from the Daaboulex fork: mouse acceleration with Raw Accel parity, profiles, per-device curves, a GUI and selectable userspace/kernel backends";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    std = {
      url = "github:Daaboulex/nix-packaging-standard/release";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.git-hooks.follows = "git-hooks";
    };
    yeetmouse-src = {
      url = "github:Daaboulex/YeetMouse/daaboulex";
      flake = false;
    };
  };

  outputs =
    inputs@{ flake-parts, ... }:
    let
      src = inputs.yeetmouse-src;
      shortRev = src.shortRev or src.dirtyShortRev or "dev";
      yeetmouseFor =
        pkgs:
        pkgs.callPackage "${src}/nix/package.nix" {
          inherit shortRev;
        };
      yeetmouseDriverFor =
        pkgs:
        pkgs.callPackage "${src}/nix/driver.nix" {
          inherit (pkgs.linuxPackages) kernel;
          inherit shortRev;
        };
      module = import "${src}/nix/module.nix" shortRev;
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      imports = [
        inputs.std.flakeModules.base
        {
          perSystem.std.option-reference = {
            "NixOS module" = inputs.self.nixosModules.default;
          };
        }
      ];

      flake = {
        nixosModules.default = module;
        overlays.default = final: _prev: {
          yeetmouse = yeetmouseFor final;
          yeetmouse-driver = yeetmouseDriverFor final;
        };
      };

      perSystem =
        { pkgs, system, ... }:
        let
          seeded = inputs.nixpkgs.lib.nixosSystem {
            inherit system;
            modules = [
              module
              {
                boot.isContainer = true;
                system.stateVersion = inputs.nixpkgs.lib.trivial.release;
                hardware.yeetmouse = {
                  enable = true;
                  rawAccel = "${src}/tests/fixtures/rawaccel/power-velocity-output-cap.json";
                };
              }
            ];
          };
        in
        {
          packages = {
            default = yeetmouseFor pkgs;
            yeetmouse = yeetmouseFor pkgs;
            yeetmouse-driver = yeetmouseDriverFor pkgs;
          };
          checks = {
            module-eval-nixos = inputs.std.lib.nixosModuleCheck {
              inherit (inputs) nixpkgs;
              inherit system module;
              config.hardware.yeetmouse.enable = true;
            };
            module-eval-kernel = inputs.std.lib.nixosModuleCheck {
              inherit (inputs) nixpkgs;
              inherit system module;
              config.hardware.yeetmouse = {
                enable = true;
                backend = "kernel";
              };
            };
            raw-accel-seed = seeded.config.systemd.units."yeetmouse.service".unit;
          };
        };
    };
}
