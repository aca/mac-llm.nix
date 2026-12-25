{ lib, ... }:
{
  nixpkgs.hostPlatform = "aarch64-darwin";
  system.stateVersion = 6;

  nix.enable = false; # Keep the existing Nix installation in charge of its daemon.
}
