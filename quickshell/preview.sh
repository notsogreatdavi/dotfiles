#!/usr/bin/env bash
# Testa a barra na sessão atual sem tocar nos symlinks: troca a polybar pela barra e o
# picom pelo deste checkout, roda em primeiro plano e desfaz tudo ao sair (Ctrl+C)
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

use_picom() {
    killall -q picom
    for _ in {1..30}; do
        pgrep -u "$UID" -x picom >/dev/null || break
        sleep 0.1
    done
    i3-msg -q "exec --no-startup-id picom --config $1"
}

restore() {
    qs -p "$DIR" kill >/dev/null 2>&1
    use_picom "$HOME/.config/picom/picom.conf"
    # 44 é o "gaps top" do i3/config, que reserva o espaço da polybar
    i3-msg -q "gaps top all set 44"
    i3-msg -q "exec --no-startup-id $HOME/.config/polybar/launch.sh"
}
trap restore EXIT
trap 'exit 130' INT TERM HUP

pkill -u "$UID" -f "polybar/scripts/bar-gaps.sh"
killall -q polybar
use_picom "$DIR/../picom/picom.conf"
# a barra reserva o próprio espaço: sobra só a margem externa do i3/config
i3-msg -q "gaps top all set 4"
qs -p "$DIR"
