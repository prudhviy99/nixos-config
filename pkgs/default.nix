# Overlay with apps that are not (yet) in nixpkgs. Each package pins an exact
# upstream release by hash; see README.md "Updating pinned apps".
final: prev: {
  claude-desktop = final.callPackage ./claude-desktop.nix { };
  grok-bot = final.callPackage ./grok-bot.nix { };
}
