# Stylix: Kanagawa for GTK/Qt apps, cursor, fonts and the console. The
# Hyprland desktop itself (bar, launcher, notifications, lock) is styled by
# hand in home/desktop with the same palette on a pure-black base.
{ pkgs, ... }:

{
  stylix = {
    enable = true;
    polarity = "dark";
    image = ../wallpapers/wall.jpg; # pure black — required by stylix, unused for colors
    base16Scheme = "${pkgs.base16-schemes}/share/themes/kanagawa.yaml";

    fonts = {
      monospace = { package = pkgs.nerd-fonts.jetbrains-mono; name = "JetBrainsMono Nerd Font"; };
      sansSerif = { package = pkgs.inter; name = "Inter"; };
      serif = { package = pkgs.noto-fonts; name = "Noto Serif"; };
      emoji = { package = pkgs.noto-fonts-color-emoji; name = "Noto Color Emoji"; };
      sizes = { applications = 11; terminal = 12; desktop = 11; popups = 11; };
    };

    cursor = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Classic";
      size = 24;
    };

    icons = {
      enable = true;
      package = pkgs.papirus-icon-theme;
      dark = "Papirus-Dark";
      light = "Papirus-Light";
    };

    targets.kmscon.enable = false;
    targets.plymouth.enable = false; # keep the black Lenovo (bgrt) boot splash
  };
}
