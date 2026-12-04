{
  description = "T3 Code nightly, Claude Code, Codex and Antigravity CLI from official release binaries, bumped hourly by CI; plus the Linux iOS cross tools Exact needs";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      names = [ "t3code" "claude-code" "codex" "antigravity-cli" "swift-bin" "xtool" "rcodesign" ];
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ];
      callAll = callPackage: lib.genAttrs names (name: callPackage ./pkgs/${name}/package.nix { });
      forAllSystems =
        f:
        lib.genAttrs systems (
          system:
          f (
            import nixpkgs {
              inherit system;
              config.allowUnfreePredicate = pkg: lib.elem (lib.getName pkg) [ "claude-code" "antigravity-cli" ];
            }
          )
        );
    in
    {
      # The Exact iOS tools (swift-bin, xtool, rcodesign) are Linux-only: a Mac has Xcode.
      packages = forAllSystems (
        pkgs:
        lib.filterAttrs (_: lib.meta.availableOn pkgs.stdenv.hostPlatform) (callAll pkgs.callPackage)
        // { default = self.packages.${pkgs.system}.t3code; }
      );

      # Replaces nixpkgs' t3code, claude-code, codex and antigravity-cli. claude-code
      # and antigravity-cli are unfree:
      # the consuming nixpkgs needs allowUnfree (or a predicate allowing it).
      overlays.default = final: _prev: callAll final.callPackage;
    };
}
