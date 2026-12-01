# nix-webauthn

NixOS and Home Manager integration for [credentialsd][credentialsd], the
WebAuthn Credential portal backend for Linux: passkeys created and used by the
browser (or by any other XDG desktop portal client) are stored behind the
system's unencrypted-secret service and unlocked through a native GTK prompt.

This repository is packaging and integration only. The daemon itself lives in
[butzist/credentialsd][fork], where the `nix` branch carries the NixOS
adaptations (trusted portal caller path, publicsuffix dat path, Zen app IDs) and
`upstream-pr` carries the portable fixes proposed upstream.

[credentialsd]: https://github.com/linux-credentials/credentialsd
[fork]: https://github.com/butzist/credentialsd

## What it provides

| Output | Kind | Purpose |
| --- | --- | --- |
| `nixosModules.default` | NixOS module | Installs credentialsd, enables the portal integration |
| `homeModules.firefox` | Home Manager module | Native messaging host + helper extension for Firefox |
| `homeModules.zen` | Home Manager module | Native messaging host + helper extension for Zen |

From the `credentialsd` input:

| Package | Purpose |
| --- | --- |
| `credentialsd` (default) | The daemon, the UI and the `credentialsd-firefox-helper` |
| `credentialsd-webext` | The prebuilt `credentialsd-helper@iinuwa.xyz` browser extension |
| `xdg-desktop-portal-credentials` | xdg-desktop-portal 1.22.1 with the Credential portal backport |

## NixOS

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nix-webauthn.url = "github:butzist/nix-webauthn";
  };

  outputs = {nixpkgs, nix-webauthn, ...}: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      modules = [
        nix-webauthn.nixosModules.default
        {
          services.credentialsd.enable = true;
        }
      ];
    };
  };
}
```

The module does three things:

1. Adds `credentialsd` to `xdg.portal.extraPortals`, so its
   `xyz.iinuwa.credentialsd.Credentials.service` user unit and its
   `org.freedesktop.impl.portal.experimental.Credential` portal definition are
   installed.
2. Maps the experimental interface to the backend in `portals.conf`:
   `org.freedesktop.impl.portal.experimental.Credential=credentialsd`.
3. Overlays `xdg-desktop-portal` with the backport that knows the Credential
   interface. Upstream xdg-desktop-portal does not ship it yet, and NixOS pins
   `pkgs.xdg-desktop-portal` for the user service, so an overlay is the only way
   to swap it in. The overlay reuses the fork's packaging file, so the portal
   store path baked into the daemon for its caller check always matches the
   portal that is actually running.

Nothing else on the host needs to change. The card reader stack, `pcsclite` and
`libfido2` are only used by the daemon, not by the portal client.

## Home Manager: Firefox

Firefox from nixpkgs already supports the portal, but it needs the native
messaging host and the helper extension to bridge WebAuthn calls:

```nix
{
  imports = [inputs.nix-webauthn.homeModules.firefox];

  programs.firefox = {
    enable = true;

    profiles.default = {
      # A sideloaded XPI stays disabled until the scope is unlocked.
      settings."extensions.autoDisableScopes" = 0;
    };
  };
}
```

The module adds the native host to `programs.firefox.nativeMessagingHosts` and
the helper XPI to `programs.firefox.profiles.default.extensions.packages`. It
only takes effect when `programs.firefox.enable` is set; profiles other than
`default` need the XPI added by hand.

## Home Manager: Zen

Zen is Firefox under the hood, so the same two pieces apply. Add the browser
flake and import the matching module:

```nix
{
  inputs.zen-browser.url = "github:0xc000022070/zen-browser-flake";

  # ...
  imports = [inputs.nix-webauthn.homeModules.zen];

  programs.zen-browser = {
    enable = true;

    profiles.default = {
      settings."extensions.autoDisableScopes" = 0;
    };
  };
}
```

The module mirrors the Firefox one for `programs.zen-browser.*`. Both modules
can be imported at once; they do not share state.

## Other applications

No integration is needed for anything that talks to the XDG portal. The portal
is the system-wide entry point: once `services.credentialsd.enable` is set, any
client of `org.freedesktop.portal.Credential` gets passkey creation and
assertion, and the browser is just one such client. Applications that use
libwebauthn with the portal backend enabled, or GTK's `WebAuthn` API, work
without extra wiring.

Browsers are the exception only because they cannot call the portal directly
for WebAuthn: they hand the request to a native messaging host, which is what
the helper extension and `credentialsd-firefox-helper` provide. Any other
Firefox- or Chromium-derived browser would need the same pair, which is why the
Home Manager modules are per browser instead of one catch-all.

## Verify

```console
$ systemctl --user status xyz.iinuwa.credentialsd.Credentials.service
$ systemctl --user status xdg-desktop-portal.service
$ cat /etc/xdg/xdg-desktop-portal/portals.conf
$ journalctl --user -u xdg-desktop-portal -u xyz.iinuwa.credentialsd.Credentials.service -f
```

A passkey registration in the browser should show the credentialsd GTK prompt.
The daemon writes no secrets into the Nix store; credentials live in the
system's secret service, keyed by the portal's relying-party IDs.

## Notes

- The Credential portal interface is still experimental; enabling the portal
  needs `XDG_DESKTOP_PORTAL_ENABLE_EXPERIMENTAL=credential` in the portal's
  environment, which the `xdg-desktop-portal-credentials` package already sets
  through a drop-in.
- `xdg.portal.config` is NixOS-level and authoritative: a
  `~/.config/xdg-desktop-portal/portals.conf` from a user session does not
  override the system file by default.
- The fork's `nix` branch is rebased on the portable fixes so the diff against
  upstream stays small; see `git log upstream-pr..nix` there.
