# Home Manager: wire the credentialsd native messaging host and helper
# extension into Zen. Import it next to `programs.zen-browser.enable`.
{credentialsd}: {
  config,
  lib,
  pkgs,
  ...
}: let
  system = pkgs.stdenv.hostPlatform.system;
  creds = credentialsd.packages.${system};
in {
  programs.zen-browser.nativeMessagingHosts = lib.mkAfter [creds.default];

  # Sideload the helper XPI into every profile. Zen keeps Firefox's
  # `extensions.autoDisableScopes`, so disable that to keep it enabled.
  programs.zen-browser.profiles = lib.mapAttrs (_: _: {
    extensions.packages = [creds.credentialsd-webext];
  }) config.programs.zen-browser.profiles;
}
