{
  description = "Local LLM inference on Apple Silicon with llama-swap and Metal";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.xz";
    darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.11";
    darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    llama-cpp.url = "github:ggml-org/llama.cpp/b13565";
    llama-cpp.inputs.nixpkgs.follows = "nixpkgs";
    llm-agents.url = "github:numtide/llm-agents.nix/e74d995463b46319bf3099c232e768a1316e562c";
    inferrax = {
      url = "github:erfanzar/inferrax/e2abe334fa745112e5eb55cbbabbb40c1117104a";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      darwin,
      home-manager,
      llama-cpp,
      llm-agents,
      inferrax,
    }:
    let
      system = "aarch64-darwin";
      pkgs = nixpkgs.legacyPackages.${system};
      llama = llama-cpp.packages.${system}.default;
      mlx = import ./inferrax.nix {
        inherit pkgs;
        src = inferrax;
      };
      port = 9931;
      url = "http://127.0.0.1:${toString port}";
      router = import ./router.nix {
        inherit llama port;
        inherit (pkgs) lib;
        inferrax = mlx;
      };
      config = pkgs.writeText "mac-llm.yaml" (builtins.toJSON router);
      models = import ./pi.models.nix { baseUrl = "${url}/v1"; };
      pi = llm-agents.packages.${system}.pi;
      serverArgs = [
        "${pkgs.llama-swap}/bin/llama-swap"
        "-listen"
        "127.0.0.1:${toString port}"
        "-config"
        "${config}"
      ];
      rebuild = darwin.packages.${system}.darwin-rebuild;
    in
    {
      packages.${system} = {
        default = pkgs.writeShellScriptBin "mac-llm" ''
          exec ${pkgs.lib.escapeShellArgs serverArgs}
        '';
        inherit llama pi;
        inherit (llm-agents.packages.${system}) codex claude-code gemini-cli;
        inferrax = mlx;
        hf = pkgs.huggingface-cli;
        switch = pkgs.writeShellScriptBin "switch" ''
          exec /usr/bin/sudo ${rebuild}/bin/darwin-rebuild switch --impure --flake .#mac-llm "$@"
        '';
      };

      homeModules.default = import ./home.nix {
        packages = self.packages.${system};
        inherit models serverArgs;
      };
      darwinModules.default = import ./module.nix {
        inherit home-manager;
        homeModule = self.homeModules.default;
      };
      darwinConfigurations.mac-llm = darwin.lib.darwinSystem {
        modules = [
          self.darwinModules.default
          ./system.nix
          ./configuration.nix
        ];
      };

      checks.${system} = {
        services = pkgs.runCommand "check-mac-llm-services" { } ''
          cp ${./services.py} services.py
          cp ${./test_services.py} test_services.py
          ${pkgs.python3}/bin/python3 -B test_services.py
          touch "$out"
        '';

        router =
          let
            mac = self.darwinConfigurations.mac-llm.config;
            hm = mac.home-manager.users.${mac.system.primaryUser};
            client = hm.programs.pi-coding-agent;
            catalog = hm.home.file."${client.configDir}/models.json".source;
            entries = pkgs.lib.concatMap (p: p.models) (builtins.attrValues client.models.providers);
          in
          assert
            client.settings.defaultProvider == "local"
            && client.settings.defaultModel == "mistral5-nano"
            && client.settings.defaultThinkingLevel == "low";
          assert hm.launchd.agents.mac-llm.config.ProgramArguments == serverArgs;
          assert builtins.sort builtins.lessThan (map (m: m.id) entries) == builtins.attrNames router.models;
          pkgs.runCommand "check-mac-llm" { } ''
            export HOME="$TMPDIR" PI_CODING_AGENT_DIR="$TMPDIR/.pi/mac-llm" PI_OFFLINE=1
            mkdir -p "$PI_CODING_AGENT_DIR"
            ln -s ${catalog} "$PI_CODING_AGENT_DIR/models.json"
            ${pkgs.llama-swap}/bin/llama-swap -config ${config} -validate
            ${pi}/bin/pi --list-models > models.txt
            awk 'NR > 1 { print $2 }' models.txt | sort > actual
            printf '%s\n' ${pkgs.lib.escapeShellArgs (builtins.attrNames router.models)} | sort > expected
            diff -u expected actual
            touch "$out"
          '';
      };
    };
}
