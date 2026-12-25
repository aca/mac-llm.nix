{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.mac-llm;
  user = config.system.primaryUser;
  active = cfg.enable && cfg.disableBackgroundServices;
  groups = lib.filterAttrs (name: _: active && (name != "spotlight" || cfg.disableSpotlight)) (
    lib.importJSON ./services.json
  );
  policy =
    assert lib.all (group: !(builtins.elem "Dock.agent" (group.agents or [ ]))) (
      builtins.attrValues groups
    );
    pkgs.writeText "mac-llm-services.json" (builtins.toJSON groups);
  command = pkgs.writeShellScriptBin "mac-llm-services" ''
    exec ${pkgs.python3}/bin/python3 -I ${./services.py} ${lib.escapeShellArg user} ${policy} "$@"
  '';
  tool = "${command}/bin/mac-llm-services";
in
{
  options.services.mac-llm.disableBackgroundServices = lib.mkEnableOption "disabling the background jobs listed in services.json";

  config = lib.mkIf (user != null) {
    environment.systemPackages = lib.optional active command;

    # Apply persistent changes only when switching. Restore our own overrides
    # on a switch with the profile disabled, including service removal.
    system.activationScripts.postActivation.text = lib.mkAfter ''
      ${lib.optionalString (cfg.enable && cfg.disableSpotlight) ''
        /usr/bin/mdutil -i off / || echo "mac-llm: check Spotlight with mdutil -s /" >&2
      ''}
      ${tool} apply
    '';

    # Some disabled jobs still load at startup. Check each domain once.
    launchd.daemons.mac-llm-services = lib.mkIf active {
      serviceConfig.RunAtLoad = true;
      serviceConfig.ProgramArguments = [
        tool
        "boot"
      ];
    };
    home-manager.users.${user} = lib.mkIf active {
      launchd.agents.mac-llm-user-services = {
        enable = true;
        config = {
          RunAtLoad = true;
          ProgramArguments = [
            tool
            "login"
          ];
        };
      };
    };
  };
}
