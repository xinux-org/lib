{
  description = "Xinux Library";

  inputs = {
    systems.url = "git+https://git.oss.uzinfocom.uz/mirrors/default?ref=main&shallow=1";

    nixpkgs.url = "git+https://git.oss.uzinfocom.uz/xinux/nixpkgs?ref=nixos-unstable&shallow=1";

    flake-utils = {
      url = "git+https://git.oss.uzinfocom.uz/mirrors/flake-utils?ref=main&shallow=1";
      inputs.systems.follows = "systems";
    };

    # NOTE: `nix flake lock --update-input flake-utils-plus` is currently NOT
    # giving us the appropriate revision. We need a fix from a recent PR in
    # FUP, so this revision is being hard coded here for now.
    flake-utils-plus = {
      url = "git+https://git.oss.uzinfocom.uz/mirrors/flake-utils-plus?ref=refs/tags/v1.6.1&shallow=1";
      inputs.flake-utils.follows = "flake-utils";
    };

    flake-compat = {
      url = "git+https://git.oss.uzinfocom.uz/mirrors/flake-compat?ref=master&shallow=1";
      flake = false;
    };

    flake-parts = {
      url = "git+https://git.oss.uzinfocom.uz/mirrors/flake-parts?ref=main&shallow=1";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    git-hooks = {
      url = "git+https://git.oss.uzinfocom.uz/mirrors/git-hooks.nix?ref=master&shallow=1";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-compat.follows = "flake-compat";
      };
    };

    treefmt-nix = {
      url = "git+https://git.oss.uzinfocom.uz/mirrors/treefmt-nix?ref=main&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs:
    let
      core-inputs = inputs // {
        src = ./.;
      };

      # Create the library, extending the nixpkgs library and merging
      # libraries from other inputs to make them available like
      # `lib.flake-utils-plus.mkApp`.
      # Usage: mkLib { inherit inputs; src = ./.; }
      #   result: lib
      mkLib = import ./xinux-lib core-inputs;

      # A convenience wrapper to create the library and then call `lib.mkFlake`.
      # Usage: mkFlake { inherit inputs; src = ./.; ... }
      #   result: <flake-outputs>
      mkFlake =
        flake-and-lib-options@{
          inputs,
          src,
          xinux ? { },
          ...
        }:
        let
          lib = mkLib {
            inherit inputs src xinux;
          };
          flake-options = removeAttrs flake-and-lib-options [
            "inputs"
            "src"
          ];
        in
        lib.mkFlake flake-options;
    in
    inputs.flake-parts.lib.mkFlake { inherit inputs; } (
      { ... }:
      {
        imports = [ ./shell.nix ];
        systems = import inputs.systems;
        flake = {
          # Put your original flake attributes here.
          inherit mkLib mkFlake;

          nixosModules = {
            user = ./modules/nixos/user/default.nix;
          };

          darwinModules = {
            user = ./modules/darwin/user/default.nix;
          };

          homeModules = {
            user = ./modules/home/user/default.nix;
          };

          xinux = rec {
            raw-config = config;

            config = {
              root = ./.;
              src = ./.;
              namespace = "xinux";
              lib-dir = "xinux-lib";

              meta = {
                name = "xinux-lib";
                title = "Xinux Library";
              };
            };

            internal-lib =
              let
                lib = mkLib {
                  src = ./.;

                  inputs = inputs // {
                    self = { };
                  };
                };
              in
              removeAttrs lib.xinux [ "internal" ];
          };
        };
      }
    );
}
