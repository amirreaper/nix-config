{
  description = "Amir's NixOS Configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    niri = {
      url = "github:YaLTeR/niri";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia = {
      url = "github:noctalia-dev/noctalia/cachix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pre-built nix-index database, rebuilt daily upstream.
    # Replaces local `nix-index` runs (~10 min of CPU) and makes `comma`
    # work immediately after a fresh install.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs: let
    # The architecture of the *development shell / formatter* outputs — this is
    # the platform the config is developed on. Each NixOS host sets its OWN
    # system (see the `system` argument passed to lib.mkHost below), so a host
    # can be a different architecture later without touching this line.
    devSystem = "x86_64-linux";

    # DevShell package set uses the same unfree policy as the NixOS
    # configuration (for NVIDIA and other host tooling).
    pkgs = import inputs.nixpkgs {
      system = devSystem;
      config.allowUnfree = true;
    };

    lib = import ./lib {inherit inputs;};

    # Forced by the `check-devshell-registry` check below so the registry's
    # asserts run in CI, not only when a devShell is entered.
    registry = import ./shells/registry.nix;
    shells = import ./shells {
      inherit inputs pkgs;
      system = devSystem;
    };
  in {
    nixosConfigurations = {
      laptop = lib.mkHost {
        hostname = "laptop";
        # Explicit, per-host architecture (overridable here if the host differs).
        system = devSystem;
        hostModules = [./hosts/laptop];
        users.amir = ./users/amir;
      };
    };

    # Centralized On-Demand Environments (GC-Resilient & Modular).
    # Each derivation keeps its own metadata in passthru.devShellMeta; the Flake
    # exposes only standard devShell outputs.
    devShells.${devSystem} = shells;

    # Linters used by CI. They are exposed as flake outputs so CI runs the
    # versions from THIS repository's flake.lock instead of the registry's
    # nixpkgs, which would drift from the code it is checking.
    packages.${devSystem} = {
      inherit (pkgs) statix deadnix shellcheck;
    };

    formatter.${devSystem} = pkgs.alejandra;

    # `nix flake check` builds these. Importing the registry runs its
    # assert-based invariants (duplicate/invalid names, unknown group members,
    # alias collisions, ...); without a checks output those asserts were only
    # exercised when somebody happened to build a devShell, so a broken
    # registry could reach main and fail on the next `dev` invocation instead.
    checks.${devSystem} = {
      devshell-registry =
        pkgs.runCommand "check-devshell-registry" {} ''
          test ${toString (builtins.length registry.shellDirs)} -gt 0
          test ${toString (builtins.length registry.groups)} -gt 0
          echo "devShell registry: OK" > "$out"
        '';
    };
  };
}
