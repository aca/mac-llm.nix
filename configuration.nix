{ lib, ... }:
{
  # The account running `nix run .#switch`; needs --impure, otherwise "mac".
  system.primaryUser =
    let
      user = builtins.getEnv "SUDO_USER";
    in
    if user != "" then user else "mac";

  services.mac-llm = {
    enable = true;
    disableSpotlight = true;
    disableBackgroundServices = true;
    # gpuMemoryMiB = 55296; # Optional 54 GiB limit for a 64 GiB machine.
  };

  # Once per machine: sudo tailscale up, then
  # sudo tailscale set --ssh --accept-routes --advertise-exit-node --operator=rok
  services.tailscale.enable = true;
  # tailscaled writes this file itself and fails on nix-darwin's symlink
  # ("path escapes from parent").
  environment.etc."resolver/ts.net".enable = lib.mkForce false;
}
