#!/usr/bin/env bash
# Abre a central no ramo pedido (root, energy ou keys). Se o shell não responder,
# a energia cai no menu rofi
branch="${1:-root}"
# o carimbo faz o shell descartar o pedido que ele só leu depois da desistência
reply="$(timeout 2 qs -p "$HOME/.config/quickshell" ipc call central toggle "$branch" "$(date +%s%3N)" 2>/dev/null)"

if [[ "$reply" != ok && "$branch" == energy ]]; then
    exec "$HOME/.config/polybar/scripts/powermenu.sh"
fi
