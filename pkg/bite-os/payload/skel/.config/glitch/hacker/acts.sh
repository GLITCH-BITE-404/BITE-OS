#!/usr/bin/env bash
here="$(dirname "$(readlink -f "$0")")"
run="${XDG_RUNTIME_DIR:-/tmp}/bite-hacker"
r=$'\e[91m' w=$'\e[97m' d=$'\e[90m' b=$'\e[1m' v=$'\e[7m' n=$'\e[0m'
printf '\e[0m\e[?25l\e[H\e[2J'
trap 'printf "\e[0m\e[?25h\e[2J\e[H"' EXIT
[ -n "${BITE_POP:-}" ] && sleep 0.25
cols=$(tput cols) rows=$(tput lines)

pick() { local a=("$@"); printf '%s' "${a[RANDOM % $#]}"; }
hex() { local s=; while ((${#s} < $1)); do s+=$(printf '%04x' $RANDOM); done; printf '%s' "${s:0:$1}"; }
ip() { printf '10.%d.%d.%d' $((RANDOM % 255)) $((RANDOM % 255)) $((RANDOM % 254 + 1)); }
at() { printf '\e[%d;%dH' "$1" "$2"; }
say() { printf '%b\n' "$2"; sleep "$1"; }
bar() {
    local i width=$((cols - 26)) full
    ((width > 30)) && width=30
    for ((i = 0; i <= width; i += RANDOM % 3 + 1)); do
        printf -v full '%*s' "$i" ''
        printf '\r%-14s %s%s%s%*s %3d%%' "$1" "$r" "${full// /█}" "$n" $((width - i)) '' $((i * 100 / width))
        sleep 0.03
    done
    printf -v full '%*s' "$width" ''
    printf '\r%-14s %s%s%s 100%%\n' "$1" "$r" "${full// /█}" "$n"
}
stamp() {
    local i
    for i in 1 2 3; do
        printf '\r%s%s%s  %s  %s' "$b" "$r" "$v" "$1" "$n"; sleep 0.12
        printf '\r%s%s  %s  %s' "$b" "$r" "$1" "$n"; sleep 0.09
    done
    printf '\r%s%s%s  %s  %s\n' "$b" "$r" "$v" "$1" "$n"
}

breach() {
    local host addr
    host="$(pick blume-core ctos-relay-07 nudle-mail tidis-lab haum-gateway invite-db umeni-vault)"
    addr="$(ip)"
    say 0.25 "${d}target${n}  $w$host$n  $addr"
    say 0.18 "${d}22/tcp${n}    open  ssh"
    say 0.12 "${d}443/tcp${n}   open  https"
    say 0.35 "${d}$((RANDOM % 50000 + 1024))/tcp${n} open  ${r}ctos-rpc${n}"
    say 0.3 "stage 1   $(hex 32)"
    say 0.3 "stage 2   $(hex 32)"
    say 0.5 "${r}firewall woke up, moving to $(ip)$n"
    bar "root shell"
    say 0.2 "uid=0(root) gid=0(root) host=$host"
    stamp "ACCESS GRANTED"
    sleep 0.7
    if [ -n "${BITE_POP:-}" ]; then touch "$run/laugh"; else anim; fi
}

crack() {
    local word i row col left churn
    word="$(pick CHOMPCHOMP WOLFTEETH HUNTER2 PASSWORD1 LETMEIN404 BADDOGGO THE-CAKE)"
    row=$((rows / 2)) col=$(((cols - ${#word} * 3) / 2)) left=()
    for ((i = 0; i < ${#word}; i++)); do left+=("$i"); done
    at $((row - 3)) "$col"; printf '%ssha512  %s%s' "$d" "$(hex 20)" "$n"
    while ((${#left[@]})); do
        for ((churn = 0; churn < 5; churn++)); do
            for i in "${left[@]}"; do
                at "$row" $((col + i * 3)); printf '%s%b%s' "$d" "\\x$(printf %x $((RANDOM % 58 + 33)))" "$n"
            done
            at $((row + 3)) "$col"; printf '%s%d tries%s' "$d" $((SECONDS * 918273 + RANDOM * 7)) "$n"
            sleep 0.05
        done
        churn=$((RANDOM % ${#left[@]})); i=${left[churn]}
        at "$row" $((col + i * 3)); printf '%s%s%s%s' "$b" "$r" "${word:i:1}" "$n"
        unset 'left[churn]'; left=("${left[@]}")
    done
    at $((row + 3)) "$col"; stamp CRACKED
    sleep 1.2
}

profile() {
    local cash=$((RANDOM % 9000 + 200)) take
    take=$((cash * (RANDOM % 60 + 20) / 100))
    say 0.5 "${d}scanning face$n"
    say 0.2 "$b$w$(pick 'DANA KOVAC' 'MILES ORTEGA' 'PRIYA STONE' 'OTTO LINDQVIST' 'JUNE HARLOW' 'REX TANAKA')$n"
    say 0.25 "${d}age$n      $((RANDOM % 45 + 19))"
    say 0.25 "${d}job$n      $(pick 'elevator tester' 'mall santa' 'Blume intern' 'ringtone composer' 'professional line-stander' 'parking officer')"
    say 0.25 "${d}secret$n   $(pick 'still uses Internet Explorer' 'password is on a sticky note' 'ghostwrites horoscopes' 'pirated a free app' 'never read the terms' 'talks to their router')"
    say 0.25 "${d}risk$n     $r$((RANDOM % 90 + 5))%$n"
    echo
    bar "bank  \$$cash"
    stamp "+ \$$take"
    sleep 1.3
}

exfil() {
    local f
    say 0.3 "${d}scp -r$n root@$(ip):/srv ."
    for f in $(printf '%s\n' payroll.db badge-list.csv cam-04.mkv keys.tar mail.mbox floorplan.dwg cat-photos.zip | shuf -n 5); do
        bar "$f"
    done
    say 0.2 "${d}wiping logs$n"
    stamp "$((RANDOM % 900 + 60)) GB TAKEN"
    sleep 1
}

trace() {
    local i hops=$((RANDOM % 4 + 8)) ms=2
    say 0.3 "${d}tracing whoever is watching us$n"
    for ((i = 1; i <= hops; i++)); do
        ms=$((ms + RANDOM % 24))
        printf '%2d  %-16s %s%4d ms%s\n' "$i" "$(ip)" "$d" "$ms" "$n"
        sleep 0.$((RANDOM % 25 + 10))
    done
    stamp "$(pick 'FOUND YOU' 'LINE CUT' 'THEY ARE NEXT DOOR')"
    sleep 1.2
}

worm() {
    local gw=$(((cols - 4) / 2)) gh=$((rows - 4)) x y i total got=1 tries
    ((gw > 26)) && gw=26
    ((gh > 12)) && gh=12
    total=$((gw * gh))
    declare -A bad
    local xs=($((gw / 2))) ys=($((gh / 2)))
    for ((y = 0; y < gh; y++)); do at $((y + 2)) 3; for ((x = 0; x < gw; x++)); do printf '%s· ' "$d"; done; done
    bad[$((gw / 2)),$((gh / 2))]=1
    while ((got < total * 9 / 10)); do
        for ((tries = 0; tries < 40; tries++)); do
            i=$((RANDOM % ${#xs[@]})); x=${xs[i]} y=${ys[i]}
            case $((RANDOM % 4)) in 0) ((x++)) ;; 1) ((x--)) ;; 2) ((y++)) ;; 3) ((y--)) ;; esac
            ((x < 0 || y < 0 || x >= gw || y >= gh)) && continue
            [ -n "${bad[$x,$y]:-}" ] && continue
            bad[$x,$y]=1 xs+=("$x") ys+=("$y") got=$((got + 1))
            at $((y + 2)) $((x * 2 + 3)); printf '%s■' "$r"
        done
        at $((gh + 3)) 3; printf '%sinfected %s%d%s / %d' "$n" "$b$r" "$got" "$n" "$total"
        sleep 0.045
    done
    at $((gh + 3)) 3; stamp "NETWORK DOWN"
    sleep 1.2
}

anim() {
    local names=(laugh mask spin crowd heads globe) name file frames k i top left skip pad line out width=60 height=25 count
    name="${BITE_ANIM:-random}"
    [ -f "$here/anim/$name.txt" ] || name="$(pick "${names[@]}")"
    file="$here/anim/$name.txt"
    if ((rows < 23 || cols < 60)) && [ -f "$here/anim/$name-small.txt" ]; then
        file="$here/anim/$name-small.txt" width=38 height=16
    elif [ "$name" = globe ]; then
        width=46 height=23
    fi
    mapfile -d $'\f' -t frames < "$file"
    count=${#frames[@]}
    [ "$name" = laugh ] || [ "$name" = globe ] && count=$((RANDOM % 20 + 32))
    ((count > 70)) && count=70
    top=$(((rows - height) / 2 + 1)) left=$(((cols - width) / 2 + 1))
    skip=$((top < 1 ? 1 - top : 0))
    ((left < 1)) && left=1
    printf '\e[2J'
    for ((k = 0; k < count; k++)); do
        out=$'\e[?2026h' i=0 pad=$r
        ((k % 9 == 4)) && pad=$b$r
        ((k % 23 == 11)) && pad=$b$w
        while IFS= read -r line; do
            ((top + i > rows)) && break
            ((i >= skip)) && out+=$'\e['"$((top + i));${left}H$pad$line"$'\e[K'
            ((++i >= height)) && break
        done <<< "${frames[k % ${#frames[@]}]}"
        printf '%s\e[?2026l' "$out"
        [ "$name" = laugh ] && ((k % 4 == 2)) && { at $((RANDOM % rows + 1)) $((RANDOM % (cols > 8 ? cols - 6 : 1) + 1)); printf '%s%sHA%s' "$b" "$w" "$n"; }
        sleep 0.07
    done
}

case "${1:-}" in
    breach | crack | profile | exfil | trace | worm | anim) "$1" ;;
esac
