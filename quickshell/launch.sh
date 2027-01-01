#!/usr/bin/env bash
# Sobe a barra Stratus. Um "i3 restart" derruba a conexão IPC do shell, então
# o exec_always precisa encerrar a instância antiga antes de subir outra
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

while qs -p "$DIR" kill >/dev/null 2>&1; do
    sleep 0.1
done
exec qs -p "$DIR"
