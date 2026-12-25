{
  packages,
  models,
  serverArgs,
}:
{ config, lib, ... }:
let
  home = config.home.homeDirectory;
  log = "${home}/Library/Logs/mac-llm.log";
in
{
  home.stateVersion = lib.mkDefault "26.11";
  home.packages = [
    packages.hf
    packages.llama
    packages.codex
    packages.claude-code
    packages.gemini-cli
  ];
  home.sessionVariables.PI_OFFLINE = "1";

  programs.pi-coding-agent = {
    enable = true;
    package = packages.pi;
    configDir = "${home}/.pi/mac-llm";
    inherit models;
    mutableSettings = true;
    settings = {
      defaultProvider = "local";
      defaultModel = "mistral5-nano";
      defaultThinkingLevel = "low";
    };
  };

  # Replace the old launcher's generated symlink on migration.
  home.file."${home}/.pi/mac-llm/models.json".force = true;

  launchd.agents.mac-llm = {
    enable = true;
    domain = "user";
    config = {
      Label = "org.nixos.mac-llm";
      ProgramArguments = serverArgs;
      EnvironmentVariables.HOME = home;
      RunAtLoad = true;
      KeepAlive = true;
      ProcessType = "Interactive";
      StandardOutPath = log;
      StandardErrorPath = log;
    };
  };
}
