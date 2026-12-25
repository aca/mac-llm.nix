{ baseUrl }:
let
  llamaProvider = "local";
  llamaName = "llama.cpp (local)";
  provider = {
    inherit baseUrl;
    api = "openai-completions";
    apiKey = "local"; # Pi expects a placeholder for this unauthenticated API.
    compat = {
      supportsStore = false;
      supportsReasoningEffort = false;
      supportsUsageInStreaming = true;
      supportsStrictMode = false;
      maxTokensField = "max_tokens";
    };
  };
  cost = {
    input = 0;
    output = 0;
    cacheRead = 0;
    cacheWrite = 0;
  };
  llamaModel = id: name: {
    inherit id cost;
    name = "${name} (${llamaProvider})";
    contextWindow = 65536;
    maxTokens = 32768;
  };
  qwenModel =
    id: name:
    llamaModel id name
    // {
      contextWindow = 131072;
      reasoning = true;
      thinkingLevelMap = {
        off = "off";
        minimal = null;
        low = "low";
        medium = null;
        high = "high";
        xhigh = "xhigh";
      };
      compat = {
        thinkingFormat = "chat-template";
        chatTemplateKwargs = {
          enable_thinking."$var" = "thinking.enabled";
          reasoning_effort."$var" = "thinking.effort";
          preserve_thinking = true;
        };
      };
    };
in
{
  "$schema" = "https://pi.dev/schemas/models.schema.json";
  providers = {
    ${llamaProvider} = provider // {
      name = llamaName;
      models = [
        (qwenModel "qwen4-35b" "Qwen4 35B-A3B")
        (
          llamaModel "mistral5-nano" "Mistral 5 Nano 95B"
          // {
            reasoning = true;
            thinkingLevelMap = {
              off = null;
              minimal = null;
              low = "low";
              medium = null;
              high = "high";
              xhigh = null;
              max = "max";
            };
            compat = {
              thinkingFormat = "chat-template";
              chatTemplateKwargs.reasoning_effort."$var" = "thinking.effort";
            };
          }
        )
        (qwenModel "qwen4-35b-uncensored" "Qwen4 35B Uncensored Heretic v3")
      ];
    };
    inferrax = provider // {
      name = "Inferrax (Mac)";
      compat = provider.compat // {
        supportsReasoningEffort = true;
      };
      models = [
        {
          id = "nemo-95b-4bit";
          inherit cost;
          name = "NemoChonk Nano 95B Standard 4-bit (MTP)";
          reasoning = true;
          input = [ "text" ];
          contextWindow = 32768;
          maxTokens = 8192;
        }
      ];
    };
  };
}
