# The desktop: Hyprland + Waybar + fuzzel + mako + hyprlock/hypridle.
# Look: pure-black base, Kanagawa accents, JetBrains Mono — minimal and fast.
#
#   hypr/hyprland.lua   compositor: look, animations, rules, keybinds
#   hypr/clamshell.sh   lid / docking
#   scripts.nix         menus (power, clipboard, wallpaper, AI, keys), osd,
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
    wifitui          # Wi-Fi TUI (NetworkManager)
    bluetui          # Bluetooth TUI
    wiremix          # audio mixer TUI
    pavucontrol
  ]);

  # wifitui in Kanagawa
  xdg.configFile."wifitui/theme.toml".text = ''
    Primary = "#${c.blue}"
    Subtle = "#${c.gray}"
    Success = "#${c.green}"
    Error = "#${c.red}"
    Normal = "#${c.white}"
    Disabled = "#${c.ink6}"
    Border = "#${c.ink4}"
    SignalHigh = "#${c.green}"
    SignalLow = "#${c.orange}"
    Saved = "#${c.springBlue}"
    TitleIcon = "󰖩  "
    NetworkSecureIcon = "󰌾 "
    NetworkOpenIcon = "󰌿 "
    NetworkUnknownIcon = "󰠥 "
    NetworkSavedIcon = "󰆓 "
    AccessPointIcon = "󰑩"
  '';
  home.sessionVariables.WIFITUI_THEME = "${config.xdg.configHome}/wifitui/theme.toml";

  # ---------------------------------------------------------------------------
  # Bar
  # ---------------------------------------------------------------------------
  programs.waybar = {
    enable = true;
    systemd.enable = true;
    settings.main = {
      layer = "top";
      position = "top";
      height = 30;
      margin-top = 4;
      margin-left = 8;
      margin-right = 8;
      spacing = 0;

      modules-left = [ "hyprland/workspaces" "mpris" ];
      modules-center = [ "custom/weather" "clock" ];
      modules-right = [
        "custom/recording" "custom/focus" "bluetooth" "network" "pulseaudio" "battery"
        "custom/dnd" "group/tray-drawer"
      ];

      "hyprland/workspaces" = {
        format = "{icon}";
        format-icons = { active = "●"; default = "○"; empty = "·"; };
        persistent-workspaces."*" = 5;
      };
      mpris = {
        format = "  {title}";
        format-paused = "  {title}";
        max-length = 36;
        tooltip-format = "{player} · {artist} — {title}";
        ignored-players = [ "firefox" "chromium" ];
      };
      clock = {
        format = "{:%a %b %d  %H:%M}";
        tooltip-format = "<tt>{calendar}</tt>";
        calendar.format.today = "<span color='#${c.blue}'><b>{}</b></span>";
      };
      "custom/weather" = {
        exec = "bar-weather";
        return-type = "json";
        interval = 900;
        restart-interval = 60;
        on-click = term "weather" "bar-weather full";
      };
      "custom/recording" = {
        exec = "rice-record status";
        return-type = "json";
        interval = "once";
        signal = 8;
        on-click = "rice-record stop";
      };
      "custom/focus" = {
        exec = "focus status";
        return-type = "json";
        interval = 10;
        signal = 10;
        on-click = "focus toggle";
        on-click-right = "focus skip";
      };
      bluetooth = {
        format = "󰂯";
        format-off = "󰂲";
        format-disabled = "󰂲";
        format-connected = "󰂱 {device_alias}";
        format-connected-battery = "󰂱 {device_alias} {device_battery_percentage}%";
        tooltip-format = "{controller_alias} · {num_connections} connected";
        on-click = term "bt-tui" "bluetui";
      };
      network = {
        format-wifi = "{icon} {essid}";
        format-ethernet = "󰈀 wired";
        format-disconnected = "󰤮 offline";
        format-icons = [ "󰤯" "󰤟" "󰤢" "󰤥" "󰤨" ];
        max-length = 20;
        tooltip-format-wifi = "{essid} · {signalStrength}%\n{ipaddr} on {ifname}";
        on-click = term "net-tui" "wifitui";
        on-click-right = "nm-connection-editor";
      };
      pulseaudio = {
        format = "{icon} {volume}%";
        format-muted = "󰝟 muted";
        format-icons.default = [ "󰕿" "󰖀" "󰕾" ];
        format-icons.headphone = "󰋋";
        scroll-step = 5;
        on-click = term "audio-tui" "wiremix";
        on-click-right = "osd mute";
      };
      battery = {
        format = "{icon} {capacity}%";
        format-charging = "󰂄 {capacity}%";
        format-plugged = "󰚥 {capacity}%";
        format-icons = [ "󰁺" "󰁼" "󰁾" "󰂀" "󰁹" ];
        states = { warning = 20; critical = 10; };
        tooltip-format = "{timeTo} · {power:.1f} W";
      };
      "custom/dnd" = {
        exec = "dnd status";
        return-type = "json";
        interval = "once";
        signal = 9;
        on-click = "dnd toggle";
      };
      "group/tray-drawer" = {
        orientation = "inherit";
        drawer = { transition-duration = 300; children-class = "tray-child"; transition-left-to-right = false; };
        modules = [ "custom/tray-arrow" "tray" ];
      };
      "custom/tray-arrow" = { format = "󰅁"; tooltip = false; };
      tray = {
        icon-size = 14;
        spacing = 8;
        ignored-entries = [ "nm-applet" "blueman" "blueman-applet" "bluetooth" ];
      };
    };

    style = ''
      * {
        font-family: "JetBrainsMono Nerd Font", monospace;
        font-size: 12px;
        font-weight: 500;
        min-height: 0;
        border: none;
        border-radius: 0;
      }
      window#waybar { background: transparent; color: #${c.white}; }
      tooltip { background: #${c.ink0}; border: 1px solid #${c.ink4}; border-radius: 10px; }
      tooltip label { color: #${c.white}; padding: 2px 4px; }

      /* pills */
      .modules-left > widget > *,
      .modules-center > widget > *,
      .modules-right > widget > * {
        background: alpha(#${c.ink0}, 0.92);
        border: 1px solid #${c.ink4};
        border-radius: 10px;
        padding: 0 11px;
        margin: 0 3px;
      }
      .modules-left > widget:first-child > * { margin-left: 0; }
      .modules-right > widget:last-child > * { margin-right: 0; }

      #workspaces { padding: 0 5px; }
      #workspaces button {
        color: #${c.ink6};
        background: transparent;
        padding: 0 5px;
        border-radius: 8px;
        transition: color 150ms ease, background 150ms ease;
      }
      #workspaces button.active { color: #${c.blue}; }
      #workspaces button.urgent { color: #${c.red}; }
      #workspaces button:hover { color: #${c.white}; background: #${c.ink3}; box-shadow: none; }

      #clock { font-weight: 700; }
      #custom-weather { color: #${c.oldWhite}; }
      #mpris { color: #${c.pink}; }
      #mpris.paused { color: #${c.gray}; }

      #custom-focus { color: #${c.gray}; }
      #custom-focus.work { color: #${c.yellow}; border-color: alpha(#${c.yellow}, 0.45); }
      #custom-focus.break { color: #${c.green}; border-color: alpha(#${c.green}, 0.45); }

      #bluetooth.connected { color: #${c.blue}; }
      #bluetooth.off, #bluetooth.disabled { color: #${c.ink6}; }
      #network.disconnected { color: #${c.red}; }
      #pulseaudio.muted { color: #${c.gray}; }
      #battery.charging, #battery.plugged { color: #${c.green}; }
      #battery.warning:not(.charging) { color: #${c.orange}; }
      #battery.critical:not(.charging) { color: #${c.red}; border-color: #${c.red}; }

      #custom-dnd.on { color: #${c.gray}; }
      #custom-recording { color: #${c.red}; border-color: alpha(#${c.red}, 0.6); }
      #custom-tray-arrow { color: #${c.blue}; }
    '';
  };

  # ---------------------------------------------------------------------------
  # Launcher + all menus
  # ---------------------------------------------------------------------------
  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        terminal = "ghostty -e";
        layer = "overlay";
        font = "JetBrainsMono Nerd Font:size=11";
        icon-theme = "Papirus-Dark";
        prompt = ''"  "'';
        width = 42;
        lines = 9;
        horizontal-pad = 20;
        vertical-pad = 16;
        inner-pad = 10;
        line-height = 20;
        letter-spacing = 0;
        match-counter = true;
        launch-prefix = "uwsm app --";
      };
      colors = {
        background = "${c.ink0}f2";
        text = "${c.white}ff";
        prompt = "${c.blue}ff";
        placeholder = "${c.gray}ff";
        input = "${c.white}ff";
        match = "${c.yellow}ff";
        selection = "${c.ink4}ff";
        selection-text = "${c.white}ff";
        selection-match = "${c.yellow}ff";
        counter = "${c.ink6}ff";
        border = "${c.ink6}ff";
      };
      border = { width = 1; radius = 12; };
    };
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
