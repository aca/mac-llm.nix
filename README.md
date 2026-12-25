# mac-llm.nix

A reproducible minimalistic LLM server configuration for Apple Silicon Macs.

Requires macOS 26+ and Nix flakes. Recommended memory is 64 GiB.


## Usage

setup nix at https://docs.determinate.systems

```sh
nix run nixpkgs#git -- clone https://github.com/aca/mac-llm.nix
cd mac-llm.nix
```

> **Before you switch** — This configuration disables Spotlight indexing and [background services](services.json),
> including iCloud, Time Machine, VoiceOver, Find My and screen sharing where macOS permits.
> Dock and SIP are untouched. Check exceptions with `mac-llm-services`.
> For indexing, also set `disableSpotlight = false;` and run `sudo mdutil -i on /` after restarting.


Install
```sh
nix run .#switch -- --option extra-substituters https://cache.numtide.com --option extra-trusted-public-keys "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
```

Download the default model (38.6 GiB).

```sh
hf download unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF NemoChonk-Nano-95B-A7B-Preview-UD-IQ3_XXS.gguf --revision 230bd63684ec5070de38c6feecec8ce2767de429 --local-dir ~/models/gguf
```

then run [pi](https://pi.dev), and say hello.
```sh
pi
```

## [Other models](MODELS.md)

Download one, then switch with `/model` in Pi.

`qwen4-35b`

```sh
hf download unsloth/Qwen4-35B-A3B-GGUF --include 'UD-Q4_K_XL/*.gguf' --revision 3260a77d6f04ad2a5b227b1915b6a1d148140fad --local-dir ~/models/gguf
```

`qwen4-35b-uncensored`

```sh
hf download OS-Software/Qwen4-35B-A3B-Uncensored-Heretic-v3-GGUF --include 'Qwen4-35B-A3B-Uncensored-Heretic-v3-UD-Q4_K_XL-*.gguf' --revision a31d2884817f3a887bf3df014d9ac4106a287b18 --local-dir ~/models/gguf
```

`nemo-95b-4bit`

```sh
hf download dsif2012/NemoChonk-Nano-95B-A7B-Preview-oQ4e-mtp --revision 682599445297c8fb44617f931e588e2fb24fc3a9 --local-dir ~/models/mlx/NemoChonk-Nano-95B-A7B-Preview-oQ4e-mtp
```
