# Package overrides shared by every host.
{ inputs, ... }:
{
  nixpkgs.overlays = [
    (import ../pkgs)
    (final: prev:
      let
        unstable = import inputs.nixpkgs-unstable {
          inherit (prev.stdenv.hostPlatform) system;
          config.allowUnfree = true;
        };
      in
      {
        inherit unstable;
        # AI CLIs release weekly; track unstable rather than the release branch.
        claude-code = unstable.claude-code;
        antigravity-cli = unstable.antigravity-cli;
        grok-build = unstable.grok-build;
        codex = inputs.codex-cli-nix.packages.${prev.stdenv.hostPlatform.system}.default;
      })
  ];
}
