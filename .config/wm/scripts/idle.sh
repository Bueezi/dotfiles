#!/bin/sh
# Noctalia's idle sleep: the desktop waits 10 more minutes, then sleep once no audio plays and rb is done
pidfile="$XDG_RUNTIME_DIR/idle-nap.pid"
[ "$1" = nap ] || { echo "usage: $0 nap noctalia" >&2; exit 1; }
echo $$ >"$pidfile"
if [ "$2" = noctalia ] && [ ! -d /sys/class/power_supply/BAT0 ]; then sleep 600; fi
while :; do
    while pw-dump | jq -e 'any(.[]; .info.props["media.class"]? == "Audio/Sink" and .info.state? == "running")' >/dev/null; do
        sleep 10
    done
    systemctl sleep --no-ask-password 2>/dev/null && break   # refused while rb/power.sh inhibit sleep
    sleep 60
done
rm -f "$pidfile"
