#!/bin/sh
# $2 = ask: prompt for the program's arguments (split on spaces)
cd "$(dirname "$1")" || exit
name=$(basename "$1"); bin=${XDG_RUNTIME_DIR:-/tmp}/${name%.*}
args=
[ "$2" = ask ] && { printf 'Arguments: '; read -r args; }
case $1 in
    *.c)        gcc -g -Wall -Wextra "$1" -o "$bin" -lm && "$bin" $args ;;
    *.cpp|*.cc) g++ -g -Wall -Wextra "$1" -o "$bin" && "$bin" $args ;;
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
