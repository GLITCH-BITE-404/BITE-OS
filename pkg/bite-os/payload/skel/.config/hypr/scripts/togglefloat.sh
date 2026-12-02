#!/usr/bin/env bash

hyprctl dispatch togglefloating >/dev/null

floating=$(hyprctl activewindow -j | jq -r .floating)
[ "$floating" != "true" ] && exit 0

read -r cx cy < <(hyprctl cursorpos | tr ',' ' ')

w=800
h=600
x=$(( cx - w/2 ))
y=$(( cy - h/2 ))

hyprctl --batch "dispatch resizeactive exact $w $h ; dispatch moveactive exact $x $y" >/dev/null
