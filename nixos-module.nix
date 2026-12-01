# NixOS: run credentialsd as the WebAuthn Credential portal backend and make
# xdg-desktop-portal able to route Credential requests to it.
{credentialsd}: {
  config,
  lib,
  pkgs,
  ...
}: let
  system = pkgs.stdenv.hostPlatform.system;
  creds = credentialsd.packages.${system};
in {
  options.services.credentialsd.enable = lib.mkEnableOption "the WebAuthn Credential portal (credentialsd)";

  config = lib.mkIf config.services.credentialsd.enable {
    # The portal frontend has to know the experimental Credential interface;
    # upstream xdg-desktop-portal does not ship it yet. NixOS hardcodes
    # pkgs.xdg-desktop-portal for the user service, so an overlay is the only
    # way to swap in the backport.
    nixpkgs.overlays = [
      (
        final: prev: {
          xdg-desktop-portal = final.callPackage "${credentialsd}/nix/xdg-desktop-portal-credentials.nix" {
            inherit (prev) xdg-desktop-portal;
          };
        }
      )
    ];

    xdg.portal = {
      enable = true;
      extraPortals = [creds.default];
      config.common."org.freedesktop.impl.portal.experimental.Credential" = "credentialsd";
    };
  };
}
