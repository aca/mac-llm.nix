{ pkgs, src }:
pkgs.rustPlatform.buildRustPackage {
  pname = "inferrax";
  version = "0.1.0-e2abe33";
  inherit src;
  cargoLock.lockFile = "${src}/Cargo.lock";
  patches = [
    ./patches/oQ4e.patch
    ./patches/local-only.patch
  ];
  buildInputs = [
    pkgs.apple-sdk_26
    (pkgs.darwinMinVersionHook "26.0")
  ];
  # Run the HTTP server tests without model weights or a GPU in the sandbox.
  cargoTestFlags = [
    "--lib"
    "server::tests"
  ];
  meta.mainProgram = "inferrax";
}
