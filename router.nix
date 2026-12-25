{
  lib,
  llama,
  inferrax,
  port,
}:
let
  # llama-swap expands HOME and allocates a backend port at runtime.
  root = "\${env.HOME}/models";
  gguf =
    file: context: extra:
    [
      "${llama}/bin/llama-server"
      "--model"
      "${root}/gguf/${file}"
      "--ctx-size"
      (toString context)
      "--parallel"
      "1"
      "--sleep-idle-seconds"
      "-1"
    ]
    ++ extra;

  qwen =
    file:
    gguf file 131072 [
      "--spec-type"
      "draft-mtp"
      "--spec-draft-n-max"
      "2"
    ];

  commands = {
    qwen4-35b = qwen "UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf";
    qwen4-35b-uncensored = qwen "Qwen4-35B-A3B-Uncensored-Heretic-v3-UD-Q4_K_XL-00001-of-00002.gguf";
    mistral5-nano = gguf "NemoChonk-Nano-95B-A7B-Preview-UD-IQ3_XXS.gguf" 65536 [
      "--chat-template-kwargs"
      (builtins.toJSON { reasoning_effort = "low"; })
    ];
    nemo-95b-4bit = [
      "${inferrax}/bin/inferrax"
      "serve"
      "${root}/mlx/NemoChonk-Nano-95B-A7B-Preview-oQ4e-mtp"
      "--plain"
      "--cc"
      "1"
      "--max-model-len"
      "32768"
      "--thinking"
      "low"
      "--prefix-cache-entries"
      "1"
      "--expert-cache-mib"
      "43008"
      "--quant"
      "mxfp4"
      "--lookahead"
      "3"
    ];
  };
in
{
  healthCheckTimeout = 180;
  unloadTimeout = 20;
  startPort = 18500;
  globalTTL = 600;
  logLevel = "warn";
  captureBuffer = 0;
  performance.disabled = true;
  helpagent.disable = true;
  security.cors.allowedOrigins = [
    "http://127.0.0.1:${toString port}"
    "http://localhost:${toString port}"
  ];
  routing.router.settings.groups.local = {
    swap = true;
    exclusive = true;
    members = builtins.attrNames commands;
  };
  models = lib.mapAttrs (id: args: {
    cmd = lib.escapeShellArgs (
      args
      ++ [
        "--host"
        "127.0.0.1"
        "--port"
        "\${PORT}"
        (if id == "nemo-95b-4bit" then "--model-name" else "--alias")
        id
      ]
    );
  }) commands;
}
