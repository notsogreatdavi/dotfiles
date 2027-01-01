#!/usr/bin/env bash
# Sobe o shell Stratus. Um "i3 restart" derruba a conexão IPC do shell, então
# o exec_always precisa encerrar a instância antiga antes de subir outra
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

while qs -p "$DIR" kill >/dev/null 2>&1; do
    sleep 0.1
done
# um dunst que sobrou ficaria dono dos avisos; ao sair, o shell assume
pkill -x dunst
exec qs -p "$DIR"
