#!/usr/bin/env bash

_uptime() {
    case $(uname -s) in
      *Darwin*|*FreeBSD*)
        boot=$(sysctl -q -n kern.boottime | awk -F'[ ,:]+' '{ print $4 }')
        now=$(date +%s)
        ;;
      *Linux*|*CYGWIN*|*MSYS*|*MINGW*)
        boot=0
        # /proc/uptime holds fractional seconds (e.g. "12345.67"), keep the integer part
        now=$(cut -d. -f1 < /proc/uptime)
        ;;
      *OpenBSD*)
        boot=$(sysctl -n kern.boottime)
        now=$(date +%s)
    esac

    duration=""
    uptime=$(($now-$boot))

    d=$(($uptime/60/60/24))
    h=$(($uptime/60/60%24))
    m=$(($uptime/60%60))

    [ "$d" -gt 0 ] && printf "%dd" $d
    [ "$h" -gt 0 ] && printf "%dh" $h
    printf "%dm" $m
}

_uptime "$@"