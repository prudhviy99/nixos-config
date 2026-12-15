#!/usr/bin/env bash
# Clamshell / docking for laptops. Called by Hyprland on lid switch, monitor
# hotplug and config reload (see hyprland.lua), or manually with Super+Ctrl+D.
#
#   lid closed + external monitor  → disable the internal panel (eDP-1)
#   lid closed + no external       → suspend, unless logind already does it
#   lid open / restore             → internal panel on at 0x0
set -eu
shopt -s nullglob
lids=(/proc/acpi/button/lid/*/state)
(( ${#lids[@]} )) || exit 0   # desktops have no lid

panel_on() {
    hyprctl eval 'hl.monitor({output="eDP-1", mode="preferred", position="0x0", scale=1, disabled=false})' >/dev/null
    hyprctl dispatch 'hl.dsp.dpms({monitor="eDP-1", action="enable"})' >/dev/null
}

if [[ ${1:-reconcile} != restore ]] && grep -q closed "${lids[@]}"; then
    if hyprctl -j monitors | jq -e 'any(.[]; .name != "eDP-1" and .name != "FALLBACK")' >/dev/null; then
        hyprctl eval 'hl.monitor({output="eDP-1", disabled=true})' >/dev/null
    else
        # Hosts where logind handles the lid (HandleLidSwitch=suspend) suspend on
        # their own — suspending here too would put the machine straight back to
        # sleep on resume.
        action=$(busctl get-property org.freedesktop.login1 /org/freedesktop/login1 \
            org.freedesktop.login1.Manager HandleLidSwitch 2>/dev/null | awk '{print $2}' | tr -d '"')
        if [[ "$action" == ignore ]]; then
            systemctl suspend
        else
            panel_on   # never leave the session without an output
        fi
    fi
else
    panel_on
fi
