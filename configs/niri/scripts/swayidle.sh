#!/usr/bin/env bash

pgrep -x swayidle -r R,S,D >/dev/null && exit 0

LOCK="$HOME/.config/niri/scripts/lock-screen.sh"

exec swayidle \
    timeout 300  "$LOCK" \
    timeout 600  'niri msg action power-off-monitors' \
    resume       "niri msg action power-on-monitors; $LOCK" \
    before-sleep "$LOCK" \
    timeout 3700 'systemctl suspend'
