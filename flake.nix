{
  description = "NixOS and Home Manager integration for credentialsd (WebAuthn credential portal)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # The `nix` branch of this fork carries the NixOS adaptations: the trusted
    # portal caller path, the publicsuffix dat path, and Zen app IDs.
    credentialsd = {
      url = "github:butzist/credentialsd/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    self,
    nixpkgs,
    credentialsd,
  }: {
    nixosModules.default = import ./nixos-module.nix {inherit credentialsd;};

    homeModules = {
      firefox = import ./home-module-firefox.nix {inherit credentialsd;};
      zen = import ./home-module-zen.nix {inherit credentialsd;};
    };
  };
}
