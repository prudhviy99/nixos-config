# Small helpers for the desktop. Menus use rofi (themes in ./rofi); notifications use mako;
# state for the Quickshell bar is pushed over `qs ipc`.
# Each is a writeShellApplication (pinned deps, shellcheck at build time).
{ pkgs, lib }:

let
  mk = name: runtimeInputs: text:
    pkgs.writeShellApplication {
      inherit name runtimeInputs text;
      excludeShellChecks = [ "SC2016" ];
    };

  # rofi --dmenu with one of the shared themes (home/desktop/rofi/*.rasi)
  rofiMenu = theme: ''rofi -dmenu -i -theme "$HOME/.config/rofi/${theme}.rasi"'';
  term = cls: cmd: "ghostty --class=${cls} -e ${cmd}";

  # ---- Power: one row of big icon buttons -----------------------------------
  menu-power = mk "menu-power" (with pkgs; [ rofi systemd procps uwsm hyprlock coreutils gnused ]) ''
    up=$(uptime -p | sed 's/^up //')
    choice=$(printf '%s\n' "󰌾" "󰤄" "󰍃" "󰜉" "󰐥" \
      | ${rofiMenu "power"} -p "Goodbye, $USER" -theme-str "textbox-uptime { str: \"up $up\"; }" -format i) || exit 0
    case "$choice" in
      0) pidof hyprlock || hyprlock ;;
      1) systemctl suspend ;;
      2) uwsm stop ;;
      3) systemctl reboot ;;
      4) systemctl poweroff ;;
    esac
  '';

  # ---- Wi-Fi (NetworkManager) --------------------------------------------------
  menu-wifi = mk "menu-wifi" (with pkgs; [ rofi networkmanager libnotify gawk coreutils gnugrep ]) ''
    radio=$(nmcli radio wifi)
    current=$(nmcli -t -f NAME,TYPE con show --active | awk -F: '$2=="802-11-wireless"{print $1; exit}')
    rows=(); actions=(); active=""
    add() { rows+=("$1"); actions+=("$2"); }
    if [[ "$radio" == enabled ]]; then
      mapfile -t nets < <(nmcli -t -e no -f SIGNAL,SECURITY,SSID dev wifi list --rescan no \
        | awk -F: '{ ssid=$0; sub(/^[^:]*:[^:]*:/, "", ssid); if (ssid !~ /[[:graph:]]/ || seen[ssid]++) next; print $1 "|" $2 "|" ssid }')
      # connected network first
      mapfile -t nets < <(printf '%s\n' "''${nets[@]}" | awk -F'|' -v cur="$current" '$3==cur{print; next} {rest[++n]=$0} END{for(i=1;i<=n;i++) print rest[i]}')
      for n in "''${nets[@]}"; do
        IFS='|' read -r sig sec ssid <<<"$n"
        if   (( sig >= 75 )); then ic="󰤨"; elif (( sig >= 50 )); then ic="󰤥"; elif (( sig >= 25 )); then ic="󰤢"; else ic="󰤟"; fi
        lock=""; [[ -n "$sec" && "$sec" != "--" ]] && lock="  󰌾"
        [[ "$ssid" == "$current" ]] && active=''${#rows[@]}
        add "$ic  $ssid$lock" "net:$ssid:$sec"
      done
      add "󰑓  Rescan" "rescan"
      add "󰖪  Turn Wi-Fi off" "off"
    else
      add "󰖩  Turn Wi-Fi on" "on"
    fi
    add "󰒓  Network settings" "settings"

    mesg="Wi-Fi off"; [[ "$radio" == enabled ]] && mesg="''${current:+Connected · $current}"; mesg=''${mesg:-Not connected}
    idx=$(printf '%s\n' "''${rows[@]}" | ${rofiMenu "menu"} -p "󰖩 " -mesg "$mesg" -format i ''${active:+-a "$active"}) || exit 0
    act=''${actions[$idx]}
    case "$act" in
      off) nmcli radio wifi off ;;
      on) nmcli radio wifi on; notify-send -a Wi-Fi "Wi-Fi on" ;;
      rescan) nmcli dev wifi rescan 2>/dev/null; sleep 2; exec "$0" ;;
      settings) setsid nm-connection-editor >/dev/null 2>&1 & ;;
      net:*)
        rest=''${act#net:}; sec=''${rest##*:}; ssid=''${rest%:*}
        if [[ "$ssid" == "$current" ]]; then
          nmcli con down id "$ssid" >/dev/null && notify-send -a Wi-Fi "Disconnected" "$ssid"; exit 0
        fi
        if nmcli -g NAME con show | grep -qxF "$ssid"; then
          out=$(nmcli con up id "$ssid" 2>&1)
        elif [[ -n "$sec" && "$sec" != "--" ]]; then
          pw=$(${rofiMenu "menu"} -p "󰌾 " -mesg "Password for $ssid" -password -l 0 </dev/null) || exit 0
          out=$(nmcli dev wifi connect "$ssid" password "$pw" 2>&1)
        else
          out=$(nmcli dev wifi connect "$ssid" 2>&1)
        fi
        if nmcli -t -f NAME con show --active | grep -qxF "$ssid"; then notify-send -a Wi-Fi "Connected" "$ssid"
        else notify-send -a Wi-Fi -u critical "Couldn't connect to $ssid" "$out"; fi ;;
    esac
  '';

  # ---- Bluetooth (bluez) ------------------------------------------------------
  menu-bluetooth = mk "menu-bluetooth" (with pkgs; [ rofi bluez libnotify gnugrep gawk coreutils ]) ''
    powered=$(bluetoothctl show | awk '/Powered:/ {print $2}')
    rows=(); actions=(); active=()
    add() { rows+=("$1"); actions+=("$2"); }
    if [[ "$powered" == yes ]]; then
      while read -r _ mac name; do
        [[ -z "$mac" ]] && continue
        info=$(bluetoothctl info "$mac")
        case "$(awk '/Icon:/ {print $2}' <<<"$info")" in
          audio-head*|audio-card) ic="󰋋" ;;
          input-mouse) ic="󰍽" ;;
          input-keyboard) ic="󰌌" ;;
          input-gaming) ic="󰊗" ;;
          phone) ic="󰏲" ;;
          *) ic="󰂯" ;;
        esac
        state=""
        if grep -q "Connected: yes" <<<"$info"; then
          state="  · connected"; active+=("''${#rows[@]}")
          bat=$(awk -F'[()]' '/Battery Percentage/ {print $2}' <<<"$info"); [[ -n "$bat" ]] && state+=" · $bat%"
        elif ! grep -q "Paired: yes" <<<"$info"; then state="  · new"; fi
        add "$ic  $name$state" "dev:$mac"
      done < <(bluetoothctl devices)
      add "󰂰  Scan for devices" "scan"
      add "󰂲  Turn Bluetooth off" "off"
    else
      add "󰂯  Turn Bluetooth on" "on"
    fi
    add "󰒓  Bluetooth settings" "settings"

    mesg="Bluetooth off"; [[ "$powered" == yes ]] && mesg="Bluetooth on"
    a=$(IFS=,; echo "''${active[*]}")
    idx=$(printf '%s\n' "''${rows[@]}" | ${rofiMenu "menu"} -p "󰂯 " -mesg "$mesg" -format i ''${a:+-a "$a"}) || exit 0
    act=''${actions[$idx]}
    case "$act" in
      off) bluetoothctl power off >/dev/null ;;
      on) bluetoothctl power on >/dev/null; sleep 1; exec "$0" ;;
      scan) notify-send -a Bluetooth -t 6000 "Scanning…" "Put your device in pairing mode"
            bluetoothctl --timeout 6 scan on >/dev/null; exec "$0" ;;
      settings) setsid blueman-manager >/dev/null 2>&1 & ;;
      dev:*)
        mac=''${act#dev:}; name=$(bluetoothctl info "$mac" | awk -F': ' '/Name:/ {print $2}')
        if bluetoothctl info "$mac" | grep -q "Connected: yes"; then
          bluetoothctl disconnect "$mac" >/dev/null && notify-send -a Bluetooth "Disconnected" "$name"
        else
          if ! bluetoothctl info "$mac" | grep -q "Paired: yes"; then
            bluetoothctl --timeout 15 pair "$mac" >/dev/null; bluetoothctl trust "$mac" >/dev/null
          fi
          if bluetoothctl --timeout 10 connect "$mac" | grep -q "successful"; then notify-send -a Bluetooth "Connected" "$name"
          else notify-send -a Bluetooth -u critical "Couldn't connect" "$name"; fi
        fi ;;
    esac
  '';

  # ---- Clipboard history ----------------------------------------------------
  menu-clipboard = mk "menu-clipboard" (with pkgs; [ rofi cliphist wl-clipboard ]) ''
    sel=$(cliphist list | ${rofiMenu "menu"} -p "󰅌 " -display-columns 2 -theme-str 'window { width: 640px; }') || exit 0
    cliphist decode <<<"$sel" | wl-copy
  '';

  # ---- Keybinding cheatsheet (from the descriptions in hyprland.lua) ---------
  menu-keys = mk "menu-keys" (with pkgs; [ rofi hyprland jq gawk ]) ''
    hyprctl binds -j \
      | jq -r '.[] | select(.description != "") |
          [ ( [ (if .modmask >= 64 then "Super" else empty end),
                (if (.modmask % 64) >= 8 then "Alt" else empty end),
                (if (.modmask % 8) >= 4 then "Ctrl" else empty end),
                (if (.modmask % 2) == 1 then "Shift" else empty end),
                .key ] | join(" + ") ), .description ] | @tsv' \
      | awk -F'\t' '!seen[$2]++ { printf "%-26s %s\n", $1, $2 }' \
      | ${rofiMenu "menu"} -p "󰌌 " -no-custom -theme-str 'window { width: 720px; } listview { lines: 14; }' >/dev/null || true
  '';

  # ---- Wallpaper: pure black by default, or pick an image --------------------
  wall = mk "wall" (with pkgs; [ rofi awww findutils coreutils procps gnugrep ]) ''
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
        idx=$({ echo "  black"; for f in "''${files[@]}"; do printf '%s\0icon\x1f%s\n' "''${f#"$dir"/}" "$f"; done; } \
          | ${rofiMenu "menu"} -p "󰸉 " -format i -theme-str 'window { width: 640px; } element-icon { size: 40px; }') || exit 0
        if [[ "$idx" == 0 ]]; then apply black; else apply "''${files[$((idx - 1))]}"; fi ;;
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
  dnd = mk "dnd" (with pkgs; [ mako quickshell gnugrep ]) ''
    tell() { qs ipc call state setDnd "$1" >/dev/null 2>&1 || true; }
    case "''${1:-toggle}" in
      toggle) makoctl mode -t do-not-disturb >/dev/null
              if makoctl mode | grep -qx do-not-disturb; then tell true; else tell false; fi ;;
      on) makoctl mode -a do-not-disturb >/dev/null; tell true ;;
      off) makoctl mode -r do-not-disturb >/dev/null; tell false ;;
    esac
  '';

  # ---- Focus timer (pomodoro): work with DND, then a break --------------------
  # State: $XDG_RUNTIME_DIR/focus = "<work|break> <end-epoch> <minutes>"
  # Log:   ~/.local/state/focus.log = "<date> <time> <minutes>" per finished session
  focus = mk "focus" (with pkgs; [ libnotify coreutils quickshell dnd ]) ''
    f="''${XDG_RUNTIME_DIR:-/tmp}/focus"
    log="''${XDG_STATE_HOME:-$HOME/.local/state}/focus.log"
    now=$(date +%s)
    say() { notify-send -a focus "$1" "$2"; }
    tell() { qs ipc call state focusChanged >/dev/null 2>&1 || true; }
    start() { echo "work $((now + $1 * 60)) $1" > "$f"; dnd on; say "Focus · $1 min" "Notifications paused."; tell; }
    stop() { rm -f "$f"; dnd off; tell; }
    case "''${1:-toggle}" in
      start) start "''${2:-25}" ;;
      toggle) if [[ -f "$f" ]]; then stop; say "Focus stopped" "Nice work."; else start 25; fi ;;
      stop) stop ;;
      skip)
        [[ -f "$f" ]] || exit 0
        read -r phase _ mins < "$f"; mins=''${mins:-25}
        if [[ "$phase" == work ]]; then
          mkdir -p "$(dirname "$log")"; echo "$(date '+%F %H:%M') $mins" >> "$log"
          brk=5; (( mins >= 50 )) && brk=10
          echo "break $((now + brk * 60)) $mins" > "$f"; dnd off
          say "Break · $brk min" "Stand up, stretch, drink water."
        else
          rm -f "$f"; say "Break over" "Ready for another session? Super+Ctrl+F"
        fi
        tell ;;
    esac
  '';

  # ---- Battery charge limit: 60 (lifespan) / 80 (balanced) / 100 (full) -------
  # Applied immediately and re-applied at login (TLP resets 75/80 at boot).
  charge-limit = mk "charge-limit" (with pkgs; [ coreutils libnotify quickshell ]) ''
    bat=""; for b in /sys/class/power_supply/BAT*; do [[ -e "$b" ]] && { bat=$b; break; }; done
    [[ -n "$bat" && -w "$bat/charge_control_end_threshold" ]] || { echo "charge-limit: no writable battery thresholds" >&2; exit 1; }
    state="''${XDG_STATE_HOME:-$HOME/.local/state}/charge-limit"
    apply() {
      local end=$1 start=$(( $1 - 5 )) cur
      cur=$(cat "$bat/charge_control_end_threshold")
      # the start threshold must stay below the end threshold at every step
      if (( end > cur )); then
        echo "$end" > "$bat/charge_control_end_threshold"; echo "$start" > "$bat/charge_control_start_threshold"
      else
        echo "$start" > "$bat/charge_control_start_threshold"; echo "$end" > "$bat/charge_control_end_threshold"
      fi
    }
    case "''${1:-}" in
      60|80|100)
        apply "$1"; mkdir -p "$(dirname "$state")"; echo "$1" > "$state"
        notify-send -a battery "Charge limit $1%" "$( [[ $1 == 100 ]] && echo "Charging to full" || echo "Stops at $1% to protect the battery" )"
        qs ipc call state chargeLimitChanged >/dev/null 2>&1 || true ;;
      restore) [[ -f "$state" ]] && apply "$(cat "$state")" ;;
      ""|get) cat "$bat/charge_control_end_threshold" ;;
      *) echo "usage: charge-limit [60|80|100|restore|get]" >&2; exit 1 ;;
    esac
  '';

  # ---- AI agent usage (for the bar's Agents panel) ---------------------------
  # Claude Code status line: Claude pipes session JSON (model, context window,
  # cost, plan rate limits) here on every update. We keep a copy for the bar and
  # print a compact line for the terminal.
  claude-statusline = mk "claude-statusline" (with pkgs; [ jq coreutils ]) ''
    in=$(cat)
    dir="''${XDG_RUNTIME_DIR:-/tmp}/agents"; mkdir -p "$dir"
    sid=$(jq -r '.session_id // "unknown"' <<<"$in")
    jq -c --argjson now "$(date +%s)" '{
        session: .session_id, name: (.session_name // null), model: .model.display_name,
        cwd: (.workspace.current_dir // .cwd), cost: (.cost.total_cost_usd // 0),
        added: (.cost.total_lines_added // 0), removed: (.cost.total_lines_removed // 0),
        ctx: .context_window.used_percentage, ctxTokens: .context_window.total_input_tokens,
        ctxSize: .context_window.context_window_size, rate: (.rate_limits // null), updated: $now }' \
      <<<"$in" > "$dir/.claude-$sid.tmp" && mv "$dir/.claude-$sid.tmp" "$dir/claude-$sid.json"
    # terminal status line: model · project · context · 5h plan usage
    jq -r '
      def pct(x): if x == null then "–" else "\(x | floor)%" end;
      "\u001b[38;2;126;156;216m\(.model.display_name)\u001b[0m"
      + "  \u001b[38;2;114;113;105m\((.workspace.current_dir // .cwd) | split("/") | last)\u001b[0m"
      + "  ctx \(pct(.context_window.used_percentage))"
      + (if .rate_limits.five_hour then "  5h \(pct(.rate_limits.five_hour.used_percentage))" else "" end)
      + (if .rate_limits.seven_day then "  wk \(pct(.rate_limits.seven_day.used_percentage))" else "" end)' <<<"$in"
  '';

  # Codex plan usage via the official `codex app-server` JSON-RPC API.
  codex-usage = mk "codex-usage" (with pkgs; [ jq coreutils gnugrep codex ]) ''
    dir="''${XDG_RUNTIME_DIR:-/tmp}/agents"; mkdir -p "$dir"
    resp=$( { printf '%s\n' \
        '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"clientInfo":{"name":"bar","version":"1"}}}' \
        '{"jsonrpc":"2.0","method":"initialized"}' \
        '{"jsonrpc":"2.0","id":2,"method":"account/rateLimits/read"}'; sleep 8; } \
      | timeout 10 codex app-server 2>/dev/null | grep -m1 '"id":2' ) || exit 0
    jq -c --argjson now "$(date +%s)" '.result.rateLimits // empty | {
        plan: .planType, updated: $now,
        fiveHour: (.primary | {used: .usedPercent, resetsAt: .resetsAt}),
        week: (.secondary | {used: .usedPercent, resetsAt: .resetsAt}) }' <<<"$resp" > "$dir/.codex.tmp" \
      && [[ -s "$dir/.codex.tmp" ]] && mv "$dir/.codex.tmp" "$dir/codex.json"
  '';

  # Everything the Agents panel shows, as one JSON object.
  agents-status = mk "agents-status" (with pkgs; [ jq coreutils findutils procps gawk ]) ''
    dir="''${XDG_RUNTIME_DIR:-/tmp}/agents"; mkdir -p "$dir"
    claude=$(find "$dir" -maxdepth 1 -name 'claude-*.json' -mmin -720 -print0 | xargs -0 -r cat | jq -s 'sort_by(-.updated)')
    codex=$(cat "$dir/codex.json" 2>/dev/null || echo null)
    running=$(ps -eo pid=,ppid=,etimes=,args= | awk '
        { n=$4; sub(/.*\//, "", n); sub(/^\./, "", n); sub(/-wrapped$/, "", n)
          if (n !~ /^(claude|codex|grok|agy|gemini|opencode|aider)$/) next
          if ($5 ~ /^(daemon|app-server|bg-pty-host|mcp)$/) next
          pid[NR]=$1; pp[NR]=$2; et[NR]=$3; nm[NR]=n; is[$1]=1 }
        END { for (i in pid) if (!is[pp[i]]) print pid[i], et[i], nm[i] }' \
      | while read -r pid et nm; do
          cwd=$(readlink "/proc/$pid/cwd" 2>/dev/null) || continue
          jq -nc --arg pid "$pid" --argjson secs "$et" --arg name "$nm" --arg cwd "$cwd" '{pid:$pid, secs:$secs, name:$name, cwd:$cwd}'
        done | jq -s '.')
    jq -nc --argjson claude "$claude" --argjson codex "$codex" --argjson running "$running" --argjson now "$(date +%s)" \
      '{now: $now, claude: $claude, codex: $codex, running: $running}'
  '';

  # ---- AI apps ----------------------------------------------------------------
  menu-ai = mk "menu-ai" (with pkgs; [ rofi ]) ''
    row() { printf '%s\0icon\x1f%s\n' "$1" "$2"; }
    choice=$({
      row "Claude" claude-desktop; row "ChatGPT" chatgpt; row "Grok Bot" grok-bot
      row "Grok (web)" web-browser; row "Gemini (web)" web-browser
      row "Claude Code" utilities-terminal; row "Codex" utilities-terminal
      row "Grok Build" utilities-terminal; row "Antigravity CLI" utilities-terminal
    } | ${rofiMenu "menu"} -p "󰚩 " -no-custom) || exit 0
    web() { setsid google-chrome-stable --app="$1" >/dev/null 2>&1 & }
    run() { setsid "$@" >/dev/null 2>&1 & }
    case "$choice" in
      "Claude Code") run ${term "ai-term" "claude"} ;;
      "Claude") run claude-desktop ;;
      "ChatGPT") run chatgpt ;;
      "Grok Bot") run grok-bot ;;
      "Grok (web)") web https://grok.com/ ;;
      "Gemini (web)") web https://gemini.google.com/app ;;
      "Codex") run ${term "ai-term" "codex"} ;;
      "Grok Build") run ${term "ai-term" "grok"} ;;
      "Antigravity CLI") run ${term "ai-term" "agy"} ;;
    esac
  '';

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

  rice-record = mk "rice-record" (with pkgs; [ wf-recorder slurp procps libnotify pulseaudio hyprland jq coreutils findutils quickshell ]) ''
    dir="$HOME/Videos/Recordings"; mkdir -p "$dir"
    refresh() { if pgrep -x wf-recorder >/dev/null; then on=true; else on=false; fi
                qs ipc call state setRecording "$on" >/dev/null 2>&1 || true; }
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
  rice-zen = mk "rice-zen" (with pkgs; [ hyprland coreutils quickshell ]) ''
    flag="''${XDG_RUNTIME_DIR:-/tmp}/rice-zen"
    if [[ -f "$flag" ]]; then rm -f "$flag"; hyprctl eval 'rice_zen(false)' >/dev/null
    else touch "$flag"; hyprctl eval 'rice_zen(true)' >/dev/null; fi
    qs ipc call bar toggleBar >/dev/null 2>&1 || true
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
    menu-power menu-wifi menu-bluetooth menu-clipboard menu-keys menu-ai wall osd dnd focus
    rice-screenshot rice-record rice-zen bar-weather charge-limit
    claude-statusline codex-usage agents-status
  ];
}
