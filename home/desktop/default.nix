# The desktop: Hyprland + Quickshell bar + rofi + mako + hyprlock/hypridle.
# Look: pure-black base, Kanagawa accents, JetBrains Mono — minimal and fast.
#
#   shell/              Quickshell bar + panels (Wi-Fi, Bluetooth, sound, battery,
#                       calendar, focus timer, agents, media, tray)
#   hypr/hyprland.lua   compositor: look, animations, rules, keybinds
#   hypr/clamshell.sh   lid / docking
#   rofi/*.rasi         launcher + menu theme (Kanagawa on black)
#   scripts.nix         menus (power, Wi-Fi, Bluetooth, clipboard, wallpaper, AI, keys), osd,
#                       focus timer, screenshot/record, zen
{ config, lib, pkgs, ... }:

let
  scripts = import ./scripts.nix { inherit pkgs lib; };

  # Kanagawa (wave) on black
  c = {
    black = "000000"; ink0 = "0d0d12"; ink1 = "16161d"; ink3 = "1f1f28"; ink4 = "2a2a37";
    ink6 = "54546d"; gray = "727169"; white = "dcd7ba"; oldWhite = "c8c093";
    blue = "7e9cd8"; springBlue = "7fb4ca"; violet = "957fb8"; pink = "938aa9";
    green = "98bb6c"; yellow = "e6c384"; orange = "ffa066"; red = "e46876";
  };

  term = cls: cmd: "ghostty --class=${cls} -e ${cmd}";

  # Every theme wallpaper + ./wallpapers in one folder for the picker
  collection = pkgs.runCommand "wallpaper-collection" { } ''
    mkdir -p $out
    for f in ${../../themes}/*/backgrounds/* ${../../wallpapers}/*; do
      case "''${f,,}" in *omarchy*|*/wall.jpg) continue ;; *.jpg|*.jpeg|*.png|*.webp) ;; *) continue ;; esac
      dir=$(basename "$(dirname "$f")")
      if [[ $dir == backgrounds ]]; then name="$(basename "$(dirname "$(dirname "$f")")")-$(basename "$f")"
      else name="$(basename "$f")"; fi
      ln -s "$f" "$out/$name"
    done
  '';
in
{
  xdg.configFile."hypr/hyprland.lua".source = ./hypr/hyprland.lua;
  xdg.configFile."hypr/clamshell.sh" = {
    source = ./hypr/clamshell.sh;
    executable = true;
  };

  home.file."Pictures/wallpapers/collection".source = collection;
  home.file."Pictures/Screenshots/.keep".text = "";
  home.file."Videos/Recordings/.keep".text = "";

  home.packages = scripts.packages ++ (with pkgs; [
    awww             # wallpaper daemon — only started when an image is chosen
    hyprshot
    hyprpicker
    grim
    slurp
    satty
    wf-recorder
    wl-clipboard
    brightnessctl
    playerctl
    libnotify
    rofi             # launcher + menus
    quickshell       # bar (`qs`)
    wiremix          # audio mixer TUI
    pavucontrol
  ]);

  # rofi: launcher + every menu share one theme (./rofi/*.rasi)
  xdg.configFile."rofi".source = ./rofi;

  # ---------------------------------------------------------------------------
  # Bar: Quickshell (./shell) — plugins in shell/plugins, listed in shell/Bar.qml
  # ---------------------------------------------------------------------------
  xdg.configFile."quickshell".source = ./shell;
  systemd.user.services.quickshell = {
    Unit = {
      Description = "Quickshell bar";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.quickshell}/bin/qs";
      Restart = "on-failure";
      RestartSec = 1;
      # the bar launches the helper scripts and apps from the user profile
      Environment = [ "PATH=/etc/profiles/per-user/${config.home.username}/bin:/run/current-system/sw/bin" ];
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # ---------------------------------------------------------------------------
  # Notifications (+ volume/brightness OSD via progress notifications)
  # ---------------------------------------------------------------------------
  services.mako = {
    enable = true;
    settings = {
      font = "JetBrainsMono Nerd Font 11";
      background-color = "#${c.ink0}f2";
      text-color = "#${c.white}";
      border-color = "#${c.ink4}";
      progress-color = "over #${c.ink4}";
      border-size = 1;
      border-radius = 10;
      padding = "12";
      margin = "10";
      width = 360;
      max-icon-size = 40;
      default-timeout = 5000;
      layer = "overlay";
      "urgency=high" = { border-color = "#${c.red}"; default-timeout = 0; };
      "mode=do-not-disturb" = { invisible = 1; };
      # (sections are written alphabetically; these must sort after the one above)
      "mode=do-not-disturb urgency=high" = { invisible = 0; };
      "mode=do-not-disturb app-name=osd" = { invisible = 0; };
      "mode=do-not-disturb app-name=focus" = { invisible = 0; };
      "app-name=osd" = {
        anchor = "bottom-center";
        margin = "0,0,80,0";
        width = 220;
        padding = "8,12";
        format = "%s";
        default-timeout = 1200;
        progress-color = "over #${c.blue}";
        text-alignment = "center";
      };
      "app-name=focus" = { border-color = "#${c.yellow}"; };
    };
  };

  # ---------------------------------------------------------------------------
  # Lock + idle
  # ---------------------------------------------------------------------------
  programs.hyprlock = {
    enable = true;
    extraConfig = ''
      general {
          hide_cursor = true
          ignore_empty_input = true
          grace = 0
      }
      auth {
          fingerprint {
              enabled = true
              ready_message = touch the sensor or type your password
              present_message = scanning…
          }
      }
      animations {
          enabled = true
          bezier = out, 0.16, 1, 0.3, 1
          animation = fadeIn, 1, 4, out
          animation = fadeOut, 1, 3, out
      }
      background {
          monitor =
          path = screenshot
          color = rgba(000000ff)
          blur_passes = 3
          blur_size = 8
          noise = 0.012
          contrast = 0.85
          brightness = 0.5
          vibrancy = 0.15
      }
      label {
          monitor =
          text = $TIME
          color = rgba(${c.white}ff)
          font_size = 96
          font_family = JetBrainsMono Nerd Font ExtraBold
          position = 0, 190
          halign = center
          valign = center
      }
      label {
          monitor =
          text = cmd[update:60000] date +"%A, %B %d"
          color = rgba(${c.blue}ff)
          font_size = 18
          font_family = JetBrainsMono Nerd Font
          position = 0, 95
          halign = center
          valign = center
      }
      label {
          monitor =
          text = $USER
          color = rgba(${c.pink}ff)
          font_size = 13
          font_family = JetBrainsMono Nerd Font
          position = 0, 25
          halign = center
          valign = center
      }
      input-field {
          monitor =
          size = 300, 52
          outline_thickness = 1
          outer_color = rgba(${c.ink6}ff)
          inner_color = rgba(${c.ink1}cc)
          font_color = rgba(${c.white}ff)
          check_color = rgba(${c.green}ff)
          fail_color = rgba(${c.red}ff)
          capslock_color = rgba(${c.yellow}ff)
          rounding = 12
          dots_size = 0.2
          dots_spacing = 0.3
          dots_center = true
          fade_on_empty = false
          placeholder_text = <span foreground="##${c.gray}">password</span>
          fail_text = $FAIL ($ATTEMPTS)
          position = 0, -40
          halign = center
          valign = center
      }
      label {
          monitor =
          text = $FPRINTPROMPT
          color = rgba(${c.gray}ff)
          font_size = 11
          font_family = JetBrainsMono Nerd Font
          position = 0, -105
          halign = center
          valign = center
      }
    '';
  };

  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "pidof hyprlock || hyprlock";
        before_sleep_cmd = "loginctl lock-session";
        after_sleep_cmd = "hyprctl dispatch 'hl.dsp.dpms({action=\"enable\"})'";
      };
      listener = [
        {
          timeout = 240; # dim
          on-timeout = "playerctl status 2>/dev/null | grep -q Playing || brightnessctl -s set 10%";
          on-resume = "brightnessctl -r";
        }
        {
          timeout = 300; # lock (skipped while media plays)
          on-timeout = "playerctl status 2>/dev/null | grep -q Playing || loginctl lock-session";
        }
      ];
    };
  };

  services.cliphist.enable = true;
  services.hyprpolkitagent.enable = true;
}
