#!/usr/bin/env bash
unset FONTCONFIG_FILE KITTY_WINDOW_ID COLORTERM TERM_PROGRAM
export TERM=linux
cd "$HOME" || exit
exec 3</dev/tty
stty -echo -icanon
trap '' INT TSTP

bite() {
    exec 1>/dev/null
    ~/.config/hypr/scripts/glitch-mode.sh bite
    sleep 5
    exit
}

nap() {
    local key
    printf '\e]104\e\\\e]110\e\\\e]111\e\\\e]112\e\\'
    IFS= read -rsn1 -t "$1" -u 3 key && bite
}

type() {
    local i
    for ((i = 0; i < ${#1}; i++)); do
        printf '%s' "${1:i:1}"
        [[ ${1:i:1} == ' ' ]] && nap 0.0$((RANDOM % 4 + 5)) || nap 0.0$((RANDOM % 4 + 2))
    done
    nap 0.18
    echo
}

prompt() {
    printf '%s' "$PS"
}

stream() {
    local line n=0
    while IFS= read -r line; do
        printf '%s\n' "$line"
        ((++n % $1)) || nap 0.016
    done
}

tty=tty3
user="$(id -un)"
private='([0-9a-fA-F]{2}:){5}|SRC=|UFW|([0-9]+[.]){3}[0-9]+'
case "${SHELL##*/}" in
    fish) PS="$(timeout 2 fish -c fish_prompt 2>/dev/null)" ;;
    bash) PS="$(timeout 2 bash -ic 'printf %s "${PS1@P}"' 2>/dev/null | tr -d '\001\002')" ;;
esac
[ -n "${PS:-}" ] || PS="[$user@$HOSTNAME ~]$ "
PS="$(printf '%s' "$PS" | sed -E 's/\x1b\][^\x07\x1b]*(\x07|\x1b\\)//g')"

issue="$(sed "s/\\\\r/$(uname -r)/g; s/\\\\l/$tty/g; s/\\\\n/$HOSTNAME/g; s/\\\\[a-zA-Z]//g" /etc/issue 2>/dev/null)"
clear
printf '%s\n\n%s login: ' "${issue:-BITE-OS $(uname -r) ($tty)}" "$HOSTNAME"
nap 0.5
type "$user"
printf 'Password: '
nap 0.55
echo
nap 0.25
printf 'Last login: %s on tty1\n' "$(LC_ALL=C date -d "$(uptime -s)" '+%a %b %e %T %Y')"
nap 0.2

prompt
nap 0.25
type fastfetch
"${SHELL:-bash}" -c 'bash ~/.config/glitch/bin/glitch-fetch.sh; true'
prompt
nap 0.9

type 'journalctl -kb --no-pager'
SYSTEMD_COLORS=16 journalctl -kb --no-pager -n 400 2>/dev/null | grep -vE "$private" | cut -c1-235 | stream 14
prompt
nap 0.4

type 'xxd /usr/bin/Hyprland | head -n 700'
xxd /usr/bin/Hyprland 2>/dev/null | head -n 700 | stream 22
prompt
nap 0.4

type "sudo bite /dev/$tty"
printf '[sudo] password for %s: ' "$user"
nap 0.5
echo
nap 0.2
echo "bite: attached to /dev/$tty ($(tput cols)x$(tput lines))"
nap 0.25
echo 'bite: opening jaws'
nap 0.35

cols=$(tput cols) rows=$(tput lines)
junk=(░ ▒ ▓ █ ▄ ▀ ■ ▌ ▐ ╬ ╫ § ¶ ¿ Ω ≡ ± 0 1 7 f x)
for ((n = 0; n < 45; n++)); do
    [ "$n" = 14 ] && (~/.config/hypr/scripts/glitch-mode.sh bite &) >/dev/null 2>&1
    for ((i = 0; i < n + 4; i++)); do
        printf '\e[%d;%dH\e[%dm%s' $((RANDOM % rows + 1)) $((RANDOM % cols + 1)) $((RANDOM % 7 + 31)) "${junk[RANDOM % ${#junk[@]}]}"
    done
    nap 0.02
done
sleep 5
