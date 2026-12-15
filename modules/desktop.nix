{ config, lib, pkgs, ... }:

{
  # ---- Hyprland (launched through UWSM so it gets a proper systemd session) ----
  programs.hyprland = {
    enable = true;
    withUWSM = true;
    xwayland.enable = true;
  };

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ]; # file pickers
  };

  environment.sessionVariables.NIXOS_OZONE_WL = "1"; # Electron/Chromium on Wayland

  # ---- Login: greetd + tuigreet (fast, minimal, Kanagawa console colors) ----
  systemd.services.greetd.restartIfChanged = false; # never kill a running session
  services.greetd = {
    enable = true;
    settings.default_session = {
      user = "greeter";
      command = lib.concatStringsSep " " [
        "${pkgs.tuigreet}/bin/tuigreet"
        "--time --time-format '%a %d %b  %H:%M'"
        "--remember --remember-user-session --asterisks"
        "--window-padding 2 --container-padding 2"
        "--theme 'border=blue;text=white;prompt=blue;time=gray;action=gray;button=blue;container=black;input=white'"
        "--cmd 'uwsm start -e -D Hyprland hyprland.desktop'"
      ];
    };
  };

  # ---- Boot splash: Lenovo logo, quiet kernel output ----
  boot.plymouth = {
    enable = true;
    theme = "bgrt";
  };
  boot.consoleLogLevel = 3;
  boot.kernelParams = [ "quiet" "splash" "udev.log_level=3" "systemd.show_status=auto" ];

  # ---- Authentication ----
  security.pam.services = {
    sudo.fprintAuth = true;
    hyprlock = { };               # lock screen (fingerprint configured in hyprlock)
    login.fprintAuth = false;     # never let fprintd hijack the password prompt
    greetd.fprintAuth = false;
    login.enableGnomeKeyring = true;
    greetd.enableGnomeKeyring = true;
  };
  security.polkit.enable = true;

  # ---- Desktop services ----
  services.gvfs.enable = true;                 # trash, MTP, network mounts
  services.gnome.gnome-keyring.enable = true;  # secrets for browsers, Claude, etc.
  programs.dconf.enable = true;
  services.blueman.enable = true;
}
