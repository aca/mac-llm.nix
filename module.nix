{ home-manager, homeModule }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.mac-llm;
  user = config.system.primaryUser;
  session = config.home-manager.users.${user}.home.sessionVariablesPackage;
in
{
  imports = [
    home-manager.darwinModules.home-manager
    ./services.nix
  ];

  options.services.mac-llm = {
    enable = lib.mkEnableOption "the local Apple Silicon model router";
    disableSpotlight = lib.mkEnableOption "disabling Spotlight indexing on the startup volume";
    gpuMemoryMiB = lib.mkOption {
      type = lib.types.nullOr lib.types.ints.positive;
      default = null;
      description = "Optional iogpu.wired_limit_mb value. Null leaves the macOS limit alone.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = pkgs.stdenv.hostPlatform.system == "aarch64-darwin";
        message = "mac-llm requires Apple Silicon.";
      }
      {
        assertion = config.system.primaryUser != null;
        message = "Set system.primaryUser to the local account that owns ~/models.";
      }
    ];

    users.users.${user}.home = lib.mkDefault "/Users/${user}";
    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      users.${user} = homeModule;
    };

    # Load Home Manager variables without taking ownership of shell dotfiles.
    environment.extraInit = ''
      if [ "$USER" = ${lib.escapeShellArg user} ]; then
        . ${session}/etc/profile.d/hm-session-vars.sh
      fi
    '';

    launchd.daemons.mac-llm-gpu = lib.mkIf (cfg.gpuMemoryMiB != null) {
      serviceConfig = {
        RunAtLoad = true;
        ProgramArguments = [
          (toString (
            pkgs.writeShellScript "mac-llm-gpu" ''
              set -eu
              limit=${toString cfg.gpuMemoryMiB}
              total=$(( $(/usr/sbin/sysctl -n hw.memsize) / 1048576 ))
              # Leave at least 8 GiB for macOS and other processes.
              if (( limit + 8192 > total )); then
                echo "mac-llm: GPU limit skipped on this memory size" >&2
                exit 0
              fi
              exec /usr/sbin/sysctl "iogpu.wired_limit_mb=$limit"
            ''
          ))
        ];
      };
    };
  };
}
