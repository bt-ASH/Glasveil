#!/usr/bin/env bash
# 幂等锁屏：已经在锁屏状态就什么都不做，否则拉起 hyprlock。
# 供 swayidle（空闲 / 休眠前 / 唤醒后）以及 system-sleep 钩子复用。
set -euo pipefail

CONF="${HYPRLOCK_CONF:-$HOME/.config/niri/hyprlock.conf}"

# 僵尸状态的 hyprlock 不算"已在锁屏"，否则会永远锁不上
pgrep -x hyprlock -r R,S,D >/dev/null && exit 0

# setsid -f：脱离 swayidle 的进程组，避免它被 swayidle 重启连带杀掉
exec setsid -f hyprlock -c "$CONF"
