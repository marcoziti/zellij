{
  description = "Zellij development environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = {
    nixpkgs,
    rust-overlay,
    flake-utils,
    ...
  }:
    flake-utils.lib.eachDefaultSystem (
      system: let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [(import rust-overlay)];
        };
        # Keep Rust, clippy, rustfmt and the WASM target in sync with CI.
        rustToolchain = (pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml).override {
          # extensions = ["rust-src"];
        };
        # The desktop terminal loads these libraries dynamically on Linux.
        linuxLibraries = with pkgs; [
          fontconfig
          libglvnd
          libxkbcommon
          wayland
          libX11
          libXcursor
          libXi
          libXrandr
          libXrender
          libxcb
        ];
      in {
        formatter = pkgs.nixfmt;

        devShells.default = pkgs.mkShellNoCC (
          {
            name = "zellij-dev";

            nativeBuildInputs = with pkgs; [
              rustToolchain
              pkg-config
              protobuf
              cmake
              perl
              git
            ];

            buildInputs = with pkgs;
              [
                openssl
                curl
                zlib
                libssh2
              ]
              ++ lib.optionals stdenv.hostPlatform.isDarwin [libiconv]
              ++ lib.optionals stdenv.hostPlatform.isLinux linuxLibraries;

            # Do not set CARGO_TARGET_DIR: debug builds embed plugins from ./target.
          }
          // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
            LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath linuxLibraries;
          }
        );
      }
    );
}
