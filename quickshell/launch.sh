#!/usr/bin/env bash
# Supervisor do shell Stratus: um só por sessão, religa o que cair e desiste depois de
# 3 quedas em 60 s. Um "i3 restart" derruba a conexão IPC do shell, então o exec_always
# troca o supervisor junto com o shell
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCK="${XDG_RUNTIME_DIR:-/tmp}/stratus-shell.lock"

# quem substitui este supervisor leva o shell dele junto: pede para sair e, se estiver
# congelado, mata. O pedido se repete até a trava sair: só o primeiro pode valer, senão
# cada um recomeça o trap e o KILL nunca chega
trap 'trap : TERM; timeout 1 qs -p "$DIR" kill >/dev/null 2>&1 9>&-; kill -KILL $(jobs -p) 2>/dev/null; exit 0' TERM

# a trava fica no fd 9, fechado (9>&-) em tudo que é filho: um programa aberto pelo shell
# não pode segurá-la. ">>" não apaga o PID de quem a tem
exec 9>>"$LOCK"
for _ in {1..100}; do
    flock -n 9 && break
    old="$(<"$LOCK")"
    # o PID pode ter sido reaproveitado: só mata o que ainda é um supervisor
    [[ "$old" =~ ^[0-9]+$ ]] && grep -qa launch.sh "/proc/$old/cmdline" 2>/dev/null && kill "$old"
    sleep 0.1 9>&-
done
flock -n 9 || exit 1
echo $$ >"$LOCK"

# shell aberto fora do supervisor; um congelado não atende ao kill
while timeout 2 qs -p "$DIR" kill >/dev/null 2>&1 9>&-; do
    sleep 0.1 9>&-
done
qs -p "$DIR" list 2>/dev/null 9>&- | sed -n 's/.*Process ID: //p' 9>&- | xargs -r kill -KILL 9>&-

# sem o relançamento do próprio Quickshell, toda queda passa pela contagem daqui
export QS_DISABLE_CRASH_HANDLER=1
falls=()
while true; do
    # um dunst que sobrou ficaria dono dos avisos; ao sair, o shell assume
    pkill -x dunst 9>&-
    qs -p "$DIR" 9>&- &
    shell=$!
    # um aviso enviado com o shell fora pode ter ativado outro antes de o novo assumir
    sleep 1 9>&-
    pkill -x dunst 9>&-
    # saída limpa é pedido: "qs kill" encerra o supervisor junto
    wait "$shell" && exit 0

    recent=("$EPOCHSECONDS")
    for fall in "${falls[@]}"; do
        ((EPOCHSECONDS - fall < 60)) && recent+=("$fall")
    done
    falls=("${recent[@]}")
    if ((${#falls[@]} >= 3)); then
        logger -t stratus-shell "3 quedas em 60 s, desistindo" 9>&-
        exit 1
    fi
    sleep 1 9>&-
done
