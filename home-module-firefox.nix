# Home Manager: wire the credentialsd native messaging host and helper
# extension into Firefox. Import it next to `programs.firefox.enable`.
{credentialsd}: {
  config,
  lib,
  pkgs,
  ...
}: let
  system = pkgs.stdenv.hostPlatform.system;
  creds = credentialsd.packages.${system};
in {
  # `credentialsd-firefox-helper` plus the native messaging manifest. Firefox
  # only launches it for the extension ID in the manifest.
  programs.firefox.nativeMessagingHosts = lib.mkAfter [creds.default];

  # Sideload the helper XPI into every profile. Home Manager links the XPI in,
  # so `extensions.autoDisableScopes = 0` is still needed to keep Firefox from
  # leaving it disabled on first start.
  programs.firefox.profiles = lib.mapAttrs (_: _: {
    extensions.packages = [creds.credentialsd-webext];
  }) config.programs.firefox.profiles;
}
