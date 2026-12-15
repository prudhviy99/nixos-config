# AI apps — everything reachable from the launcher, or Super+A for a picker.
#
#   Native desktop apps : Claude (official Linux beta), ChatGPT (official),
#                         Grok Bot (official AppImage), Antigravity (Google)
#   Web apps            : Gemini and Grok (no Linux desktop app exists) open
#                         in their own Chrome app window, with your Chrome login
#   Terminal agents     : claude, codex, grok, agy (Antigravity CLI — Google's
#                         successor to Gemini CLI)
{ pkgs, lib, ... }:

let
  iconsRev = "a3b1928ca23eb004d33577c7473474aeb0d58bef"; # homarr-labs/dashboard-icons
  icon = name: hash: pkgs.fetchurl {
    url = "https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons@${iconsRev}/svg/${name}.svg";
    inherit hash;
  };

  webapps = {
    gemini = {
      name = "Gemini";
      url = "https://gemini.google.com/app";
      icon = icon "google-gemini" "sha256-zaLfZjHV+iJ94/oE7XjPNU+RC6kqnwhudFVlXBCtnQk=";
    };
    grok = {
      name = "Grok";
      url = "https://grok.com/";
      icon = icon "grok-dark" "sha256-gFZ/7+jwo4vhsXivRzS53BgEfO2B5Pgecg3ufbhOxEM=";
    };
  };
in
{
  home.packages = with pkgs; [
    # desktop apps
    claude-desktop   # pkgs/claude-desktop.nix
    chatgpt
    grok-bot         # pkgs/grok-bot.nix
    antigravity-ide

    # terminal agents
    claude-code
    codex
    grok-build
    antigravity-cli
  ];

  xdg.desktopEntries = lib.mapAttrs (id: app: {
    inherit (app) name icon;
    genericName = "AI assistant";
    exec = "google-chrome-stable --app=${app.url}";
    categories = [ "Network" "Utility" ];
    terminal = false;
  }) webapps;
}
