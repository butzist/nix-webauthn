{
  description = "NixOS + Home Manager integration for credentialsd (WebAuthn credential portal)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    credentialsd.url = "github:butzist/credentialsd/nix";
  };

  outputs = inputs@{ self, nixpkgs, flake-parts, credentialsd, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-linux" ];

      flake = {
        nixosModules.default = { pkgs, ... }: {
          xdg.portal = {
            enable = true;
            extraPortals = [ credentialsd.packages.${pkgs.system}.default ];
            config.common."org.freedesktop.impl.portal.experimental.Credential" = "credentialsd";
          };
        };

        homeModules = {
          firefox = { pkgs, lib, config, ... }:
            lib.mkIf (config.programs.firefox.enable or false) {
              programs.firefox.nativeMessagingHosts =
                (config.programs.firefox.nativeMessagingHosts or []) ++ [ credentialsd.packages.${pkgs.system}.default ];
              programs.firefox.profiles.default.extensions.packages =
                (config.programs.firefox.profiles.default.extensions.packages or []) ++ [ credentialsd.packages.${pkgs.system}.credentialsd-webext ];
            };

          zen = { pkgs, lib, config, ... }:
            lib.mkIf (config.programs.zen-browser.enable or false) {
              programs.zen-browser.nativeMessagingHosts =
                (config.programs.zen-browser.nativeMessagingHosts or []) ++ [ credentialsd.packages.${pkgs.system}.default ];
              programs.zen-browser.profiles.default.extensions.packages =
                (config.programs.zen-browser.profiles.default.extensions.packages or []) ++ [ credentialsd.packages.${pkgs.system}.credentialsd-webext ];
            };
        };
      };
    };
}