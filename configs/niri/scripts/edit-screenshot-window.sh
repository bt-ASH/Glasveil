#!/usr/bin/env bash
# 窗口截图并进入 satty 标注 / Window screenshot + satty annotate
# 与 edit-screenshot.sh 同套路：niri 截图后图片进剪贴板，
# 等剪贴板变化再喂给 satty。带超时，取消截图不会卡住后台。

CLIPNOW=$(wl-paste | sha1sum)

niri msg action screenshot-window

i=0
while [ "$(wl-paste | sha1sum)" = "$CLIPNOW" ]; do
    [ "$i" -ge 300 ] && exit 0   # 约 15s 无变化（用户取消）则退出
    sleep .05
    i=$((i + 1))
done

wl-paste | satty -f -
