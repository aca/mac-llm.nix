# Model downloads

After `nix run .#switch`, run the block for the model you want as your
regular user. Add `--dry-run` to preview the transfer. In Pi, switch with
`/model` once the download finishes. Review the publisher's model license
before use or redistribution.

## mistral5-nano

This ID loads the [Unsloth IQ3_XXS GGUF](https://huggingface.co/unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF)
directly by its published filename.

```sh
hf download unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF \
  NemoChonk-Nano-95B-A7B-Preview-UD-IQ3_XXS.gguf \
  --revision 230bd63684ec5070de38c6feecec8ce2767de429 \
  --local-dir ~/models/gguf
```

## qwen4-35b

[Unsloth UD-Q4_K_XL](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF)
comes in two shards. Keep both in the `UD-Q4_K_XL` directory created by `hf`.

```sh
hf download unsloth/Qwen4-35B-A3B-GGUF \
  --include 'UD-Q4_K_XL/*.gguf' \
  --revision 3260a77d6f04ad2a5b227b1915b6a1d148140fad \
  --local-dir ~/models/gguf
```

If both shards already live directly in `~/models/gguf`, link them once
instead of downloading another copy.

```sh
mkdir -p ~/models/gguf/UD-Q4_K_XL
ln -s ~/models/gguf/Qwen4-35B-A3B-UD-Q4_K_XL-*.gguf ~/models/gguf/UD-Q4_K_XL/
```

## qwen4-35b-uncensored

[Heretic v3](https://huggingface.co/OS-Software/Qwen4-35B-A3B-Uncensored-Heretic-v3-GGUF)
is a modified community model. Both shards live directly in `~/models/gguf`.

```sh
hf download OS-Software/Qwen4-35B-A3B-Uncensored-Heretic-v3-GGUF \
  --include 'Qwen4-35B-A3B-Uncensored-Heretic-v3-UD-Q4_K_XL-*.gguf' \
  --revision a31d2884817f3a887bf3df014d9ac4106a287b18 \
  --local-dir ~/models/gguf
```

## nemo-95b-4bit

The [oQ4e MTP checkpoint](https://huggingface.co/dsif2012/NemoChonk-Nano-95B-A7B-Preview-oQ4e-mtp)
uses the bundled [Inferrax](https://github.com/erfanzar/inferrax) backend
on macOS 26 or newer. The preset allocates a 42 GiB expert cache.

```sh
hf download dsif2012/NemoChonk-Nano-95B-A7B-Preview-oQ4e-mtp \
  --revision 682599445297c8fb44617f931e588e2fb24fc3a9 \
  --local-dir ~/models/mlx/NemoChonk-Nano-95B-A7B-Preview-oQ4e-mtp
```

[inferrax.nix](inferrax.nix) builds the pinned Rust source. The patches add
MXFP4 expert support for this checkpoint and reject browser-origin requests
to the backend. The upstream MIT notice is in [patches/LICENSE](patches/LICENSE).
