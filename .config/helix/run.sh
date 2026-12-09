#!/bin/sh
# $2 = ask: prompt for the program's arguments (split on spaces); gdb: run it in gdb
cd "$(dirname "$1")" || exit
name=$(basename "$1"); bin=${XDG_RUNTIME_DIR:-/tmp}/${name%.*}
args= mode=$2
[ "$2" = ask ] && { printf 'Arguments: '; read -r args; }
[ "$2" = gdb ] && case $1 in *.c|*.cpp|*.cc) ;; *) echo "No gdb for $1"; exit 1 ;; esac
go() { if [ "$mode" = gdb ]; then gdb -q -ex run --args "$bin"; else "$bin" $args; fi; }
case $1 in
    *.c)        gcc -g -Wall -Wextra "$1" -o "$bin" -lm && go ;;
    *.cpp|*.cc) g++ -g -Wall -Wextra "$1" -o "$bin" && go ;;
    *.rs)       rustc -g "$1" -o "$bin" && "$bin" $args ;;
    *.py)       python3 "$1" $args ;;
    *.lua)      lua "$1" $args ;;
    *.rb)       ruby "$1" $args ;;
    *.nim)      nim c --hints:off -o:"$bin" "$1" && "$bin" $args ;;
    *.js|*.mjs) node "$1" $args ;;
    # enums/namespaces need --experimental-transform-types
    *.ts|*.mts) node --disable-warning=ExperimentalWarning "$1" $args ;;
    *.typ)      typst compile "$1" && setsid -f xdg-open "${1%.*}.pdf" >/dev/null 2>&1 ;;
    *)          echo "No run command for $1"; false ;;
esac
printf '\n[exit %s]\n' "$?"
