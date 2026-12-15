# Home Manager entry point for fedal.
{ ... }:

{
  imports = [
    ./desktop
    ./apps.nix
    ./ai.nix
    ./shell.nix
    ./tmux.nix
    ./git.nix
    ./ghostty.nix
    ./nvim.nix
  ];

  home.username = "fedal";
  home.homeDirectory = "/home/fedal";
  home.stateVersion = "26.05"; # do not change

  programs.home-manager.enable = true;

  # Don't restart the live UWSM graphical-session tree during a switch; that
  # can tear Hyprland down. New/changed services start on next login.
  systemd.user.startServices = false;

  # Stylix themes GTK/Qt apps, cursor, btop, VS Code, etc. with Kanagawa.
  # The desktop pieces below are styled by hand (black base) in home/desktop.
  stylix.targets = {
    hyprland.enable = false;
    hyprlock.enable = false;
    waybar.enable = false;
    fuzzel.enable = false;
    mako.enable = false;
    starship.enable = false;
    neovim.enable = false;
    tmux.enable = false;
    fzf.enable = false;
  };

  xdg.enable = true;
  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };

  # Hide tray applets already represented by bar modules
  xdg.configFile."autostart/blueman.desktop".text = "[Desktop Entry]\nHidden=true\n";
}
