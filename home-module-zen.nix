# Home Manager: wire the credentialsd native messaging host and helper
# extension into Zen. Import it next to `programs.zen-browser.enable`.
{credentialsd}: {
  pkgs,
  ...
}: let
  system = pkgs.stdenv.hostPlatform.system;
  creds = credentialsd.packages.${system};
in {
  programs.zen-browser.nativeMessagingHosts = [creds.default];

  # Sideload the helper XPI into the default profile. Zen keeps Firefox's
  # `extensions.autoDisableScopes`, so disable that to keep it enabled.
  programs.zen-browser.profiles.default.extensions.packages = [creds.credentialsd-webext];
}
