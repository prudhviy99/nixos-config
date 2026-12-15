# Small helpers for the desktop. Menus use fuzzel; notifications use mako.
# Each is a writeShellApplication (pinned deps, shellcheck at build time).
{ pkgs, lib }:

let
  mk = name: runtimeInputs: text:
    pkgs.writeShellApplication {
      inherit name runtimeInputs text;
      excludeShellChecks = [ "SC2016" ];
    };

  # fuzzel --dmenu with a prompt; $1 = prompt, $2 = lines, $3 = width
  menu = ''
    menu() { fuzzel --dmenu --prompt "$1  " --lines "''${2:-8}" --width "''${3:-32}" --no-sort; }
  '';
  term = cls: cmd: "ghostty --class=${cls} -e ${cmd}";

  # ---- Power ----------------------------------------------------------------
  menu-power = mk "menu-power" (with pkgs; [ fuzzel systemd procps uwsm hyprlock ]) (menu + ''
    choice=$(printf '%s\n' "󰌾  Lock" "󰤄  Suspend" "󰍃  Log out" "󰜉  Reboot" "󰐥  Shut down" \
      | menu "" 5 22) || exit 0
    case "$choice" in
      *Lock) pidof hyprlock || hyprlock ;;
      *Suspend) systemctl suspend ;;
      *"Log out") uwsm stop ;;
      *Reboot) systemctl reboot ;;
      *"Shut down") systemctl poweroff ;;
    esac
  '');

  # ---- Clipboard history ----------------------------------------------------
  menu-clipboard = mk "menu-clipboard" (with pkgs; [ fuzzel cliphist wl-clipboard ]) ''
    sel=$(cliphist list | fuzzel --dmenu --prompt "󰅌  " --with-nth 2 --width 60 --lines 12) || exit 0
    cliphist decode <<<"$sel" | wl-copy
  '';

  # ---- Keybinding cheatsheet (from the descriptions in hyprland.lua) ---------
  menu-keys = mk "menu-keys" (with pkgs; [ fuzzel hyprland jq gnused ]) ''
    hyprctl binds -j \
      | jq -r '.[] | select(.description != "") |
          [ ( [ (if .modmask >= 64 then "Super" else empty end),
                (if (.modmask % 64) >= 8 then "Alt" else empty end),
                (if (.modmask % 8) >= 4 then "Ctrl" else empty end),
                (if (.modmask % 2) == 1 then "Shift" else empty end),
                .key ] | join(" + ") ), .description ] | @tsv' \
      | awk -F'\t' '!seen[$2]++ { printf "%-28s %s\n", $1, $2 }' \
      | fuzzel --dmenu --prompt "󰌌  " --width 64 --lines 16 --no-sort >/dev/null || true
  '';

  # ---- Wallpaper: pure black by default, or pick an image --------------------
  wall = mk "wall" (with pkgs; [ fuzzel awww findutils coreutils procps gnugrep ]) ''
    state="''${XDG_STATE_HOME:-$HOME/.local/state}/wallpaper"
    dir="$HOME/Pictures/wallpapers"
    apply() {
      if [[ "$1" == black ]]; then
        pkill -x awww-daemon 2>/dev/null || true     # nothing to draw: Hyprland's background is black
      else
        if ! awww query >/dev/null 2>&1; then
          setsid awww-daemon >/dev/null 2>&1 &
          for _ in $(seq 40); do awww query >/dev/null 2>&1 && break; sleep 0.05; done
        fi
        awww img "$1" --resize crop --transition-type fade --transition-duration 0.6 >/dev/null 2>&1 || true
      fi
      mkdir -p "$(dirname "$state")"; printf '%s\n' "$1" > "$state"
    }
    case "''${1:-menu}" in
      restore) cur=$(cat "$state" 2>/dev/null || echo black); [[ "$cur" == black || -f "$cur" ]] || cur=black
               [[ "$cur" == black ]] || apply "$cur" ;;
      black) apply black ;;
      menu)
        mapfile -t files < <(find -L "$dir" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) | sort)
        pick=$({ echo "  black"; for f in "''${files[@]}"; do echo "''${f#"$dir"/}"; done; } \
          | fuzzel --dmenu --prompt "󰸉  " --width 50 --lines 12) || exit 0
        if [[ "$pick" == *black ]]; then apply black; else apply "$dir/$pick"; fi ;;
      *) apply "$(realpath "$1")" ;;
    esac
  '';

  # ---- Volume / brightness OSD (mako progress notification) -----------------
  osd = mk "osd" (with pkgs; [ wireplumber brightnessctl libnotify gawk coreutils ]) ''
    show() { notify-send -a osd -t 1200 -h string:x-canonical-private-synchronous:osd -h "int:value:$2" "$1"; }
    vol() {
      local v; v=$(wpctl get-volume @DEFAULT_AUDIO_SINK@)
      if [[ "$v" == *MUTED* ]]; then show "󰝟  muted" 0
      else v=$(awk '{printf "%d", $2*100}' <<<"$v"); show "󰕾  $v%" "$v"; fi
    }
    case "$1" in
      up) wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+; vol ;;
      down) wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-; vol ;;
      mute) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle; vol ;;
      mic) wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
           if wpctl get-volume @DEFAULT_AUDIO_SOURCE@ | grep -q MUTED; then show "󰍭  mic muted" 0; else show "󰍬  mic on" 100; fi ;;
      bright-up) brightnessctl -q -e4 set 5%+; b=$(brightnessctl -m | cut -d, -f4 | tr -d %); show "󰃠  $b%" "$b" ;;
      # -n2 keeps the panel from going fully black
      bright-down) brightnessctl -q -e4 -n2 set 5%-; b=$(brightnessctl -m | cut -d, -f4 | tr -d %); show "󰃞  $b%" "$b" ;;
    esac
  '';

  # ---- Do-not-disturb (mako mode) -------------------------------------------
  dnd = mk "dnd" (with pkgs; [ mako procps ]) ''
    on() { makoctl mode | grep -qx do-not-disturb; }
    case "''${1:-status}" in
      toggle) makoctl mode -t do-not-disturb >/dev/null; pkill -RTMIN+9 waybar || true ;;
      on) makoctl mode -a do-not-disturb >/dev/null; pkill -RTMIN+9 waybar || true ;;
      off) makoctl mode -r do-not-disturb >/dev/null; pkill -RTMIN+9 waybar || true ;;
      status)
        if on; then echo '{"text":"󰂛","class":"on","tooltip":"Do not disturb — click to turn off"}'
        else echo '{"text":"󰂚","class":"off","tooltip":"Notifications on — click for do not disturb"}'; fi ;;
    esac
  '';

  # ---- Focus timer (pomodoro): 25 min focus with DND, 5 min break ------------
  focus = mk "focus" (with pkgs; [ libnotify procps coreutils dnd ]) ''
    f="''${XDG_RUNTIME_DIR:-/tmp}/focus"
    WORK=$((25 * 60)); BREAK=$((5 * 60))
    now=$(date +%s)
    refresh() { pkill -RTMIN+10 waybar || true; }
    say() { notify-send -a focus "$1" "$2"; }
    start() { echo "$1 $((now + $2))" > "$f"; }
    case "''${1:-status}" in
      toggle)
        if [[ -f "$f" ]]; then rm -f "$f"; dnd off; say "Focus stopped" "Nice work."
        else start work "$WORK"; dnd on; say "Focus · 25 min" "Notifications paused. Right-click the timer to skip."; fi
        refresh ;;
      skip)
        [[ -f "$f" ]] || exit 0
        read -r phase _ < "$f"
        if [[ "$phase" == work ]]; then start break "$BREAK"; dnd off; say "Break · 5 min" "Stand up, stretch, drink water."
        else rm -f "$f"; say "Break over" "Press Super+Ctrl+F for another session."; fi
        refresh ;;
      status)
        if [[ ! -f "$f" ]]; then
          echo '{"text":"󰔟","class":"idle","tooltip":"Start a 25-min focus session (Super+Ctrl+F)"}'; exit 0
        fi
        read -r phase end < "$f"
        if (( now >= end )); then "$0" skip; exec "$0" status; fi
        left=$(( (end - now + 59) / 60 ))
        if [[ "$phase" == work ]]; then
          printf '{"text":"󰔟 %sm","class":"work","tooltip":"Focus — %s min left · right-click to skip"}\n' "$left" "$left"
        else
          printf '{"text":"󰅶 %sm","class":"break","tooltip":"Break — %s min left"}\n' "$left" "$left"
        fi ;;
    esac
  '';

  # ---- AI apps ----------------------------------------------------------------
  menu-ai = mk "menu-ai" (with pkgs; [ fuzzel ]) (menu + ''
    choice=$(printf '%s\n' "󰚩  Claude" "  ChatGPT" "  Grok Bot" "  Grok (web)" "󰊭  Gemini (web)" \
      "  Claude Code" "  Codex" "  Grok Build" "  Antigravity CLI" | menu "AI" 9 26) || exit 0
    web() { setsid google-chrome-stable --app="$1" >/dev/null 2>&1 & }
    run() { setsid "$@" >/dev/null 2>&1 & }
    case "$choice" in
      *"Claude Code") run ${term "ai-term" "claude"} ;;
      *Claude) run claude-desktop ;;
      *ChatGPT) run chatgpt ;;
      *"Grok Bot") run grok-bot ;;
      *"Grok (web)") web https://grok.com/ ;;
      *"Gemini (web)") web https://gemini.google.com/app ;;
      *Codex) run ${term "ai-term" "codex"} ;;
      *"Grok Build") run ${term "ai-term" "grok"} ;;
      *"Antigravity CLI") run ${term "ai-term" "agy"} ;;
    esac
  '');

  # ---- Capture ---------------------------------------------------------------
  rice-screenshot = mk "rice-screenshot" (with pkgs; [ grim slurp satty wl-clipboard libnotify coreutils ]) ''
    dir="$HOME/Pictures/Screenshots"; mkdir -p "$dir"
    file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
    geo=$(slurp -d -b 00000088 -c 7e9cd8ff -w 1) || exit 0
    grim -g "$geo" - | satty --filename - --output-filename "$file" \
      --early-exit --copy-command wl-copy --actions-on-enter save-to-clipboard \
      --initial-tool brush --corner-roundness 8
    if [[ -f "$file" ]]; then notify-send -a Screenshot -i "$file" "Screenshot saved" "$(basename "$file")"; fi
  '';

  rice-record = mk "rice-record" (with pkgs; [ wf-recorder slurp procps libnotify pulseaudio hyprland jq coreutils findutils ]) ''
    dir="$HOME/Videos/Recordings"; mkdir -p "$dir"
    refresh() { pkill -RTMIN+8 waybar || true; }
    if [[ "''${1:-}" == status ]]; then
      if pgrep -x wf-recorder >/dev/null; then echo '{"text":"󰑋 rec","tooltip":"Recording — click to stop"}'
      else echo '{"text":""}'; fi
      exit 0
    fi
    if pgrep -x wf-recorder >/dev/null; then
      pkill -INT -x wf-recorder; sleep 0.5; refresh
      notify-send -a Recorder "Recording saved" "$(find "$dir" -maxdepth 1 -type f -printf '%T@ %f\n' | sort -n | tail -1 | cut -d' ' -f2-)"
      exit 0
    fi
    case "''${1:-region}" in
      region) geo=$(slurp -d -c 7e9cd8ff) || exit 0; args=(-g "$geo") ;;
      screen) args=(-o "$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')") ;;
      *) exit 0 ;;
    esac
    [[ "''${2:-}" == audio ]] && args+=(--audio="$(pactl get-default-sink).monitor")
    setsid wf-recorder "''${args[@]}" -f "$dir/$(date +%Y-%m-%d_%H-%M-%S).mp4" >/dev/null 2>&1 &
    sleep 0.3; refresh
  '';

  # ---- Zen: no gaps / borders / bar ------------------------------------------
  rice-zen = mk "rice-zen" (with pkgs; [ hyprland procps coreutils ]) ''
    flag="''${XDG_RUNTIME_DIR:-/tmp}/rice-zen"
    if [[ -f "$flag" ]]; then rm -f "$flag"; hyprctl eval 'rice_zen(false)' >/dev/null
    else touch "$flag"; hyprctl eval 'rice_zen(true)' >/dev/null; fi
    pkill -SIGUSR1 waybar || true
  '';

  # ---- Weather for the bar (your original script) ----------------------------
  bar-weather = mk "bar-weather" (with pkgs; [ curl jq ]) ''
    if [[ "''${1:-}" == "full" ]]; then
      curl --silent --show-error --fail --max-time 20 "https://wttr.in/?F" \
        || printf "\nUnable to load the weather from wttr.in.\n"
      printf "\nPress Enter to close..."; IFS= read -r _; exit
    fi
    data=$(curl --silent --fail --max-time 10 "https://wttr.in/?format=j1") || exit 1
    code=$(jq -r '.current_condition[0].weatherCode // empty' <<<"$data")
    temp=$(jq -r '.current_condition[0].temp_C' <<<"$data")
    tip=$(jq -r '.current_condition[0] | "\(.weatherDesc[0].value), \(.temp_C)°C (feels like \(.FeelsLikeC)°C)"' <<<"$data")
    case "$code" in
      113) icon="󰖙" ;;
      116) icon="󰖕" ;;
      119|122) icon="󰖐" ;;
      143|248|260) icon="󰖑" ;;
      200|386|389|392|395) icon="󰖓" ;;
      179|182|185|227|230|281|284|317|320|323|326|329|332|335|338|350|362|365|368|371|374|377) icon="󰖘" ;;
      *) icon="󰖗" ;;
    esac
    jq -nc --arg text "$icon ''${temp}°" --arg tooltip "$tip" '{text: $text, tooltip: $tooltip}'
  '';
in
{
  packages = [
    menu-power menu-clipboard menu-keys menu-ai wall osd dnd focus
    rice-screenshot rice-record rice-zen bar-weather
  ];
}
