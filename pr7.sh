#!/bin/bash

set -o pipefail
unset GETOPT_COMPATIBLE POSIXLY_CORRECT

show_users() {
    if ! { getent passwd | cut -d: -f1,6 | LC_ALL=C sort -t: -k1,1; } 2>/dev/null; then
        printf 'Error: cannot list users.\n' >&2
        return 1
    fi
}

show_processes() {
    if ! ps -eo pid,user,comm --sort=pid 2>/dev/null; then
        printf 'Error: cannot list processes.\n' >&2
        return 1
    fi
}

show_help() {
    cat <<'HELP'
Usage: ./pr7.sh [OPTIONS]
  -u, --users          List users and home directories
  -p, --processes      List processes sorted by PID
  -h, --help           Show help and exit
  -l, --log PATH       Redirect stdout to PATH
  -e, --errors PATH    Redirect stderr to PATH
HELP
}

set_log() {
    local fd
    if ! { exec {fd}>"$1"; } 2>/dev/null; then
        printf "Error: cannot write log to '%s'.\n" "$1" >&2
        return 1
    fi
    exec 1>&"$fd"
    exec {fd}>&-
}

set_errors() {
    local fd
    if ! { exec {fd}>"$1"; } 2>/dev/null; then
        printf "Error: cannot write errors to '%s'.\n" "$1" >&2
        return 1
    fi
    exec 2>&"$fd"
    exec {fd}>&-
}

parsed=$(getopt -s bash -q -o uphl:e: --long users,processes,help,log:,errors: -- "$@")
parse_status=$?
if (( parse_status > 1 )); then
    printf 'Error: getopt failed.\n' >&2
    exit 1
fi
eval "set -- $parsed"

actions=()
help=0
unset log_path errors_path

while true; do
    case "$1" in
        -u|--users)     actions+=(show_users); shift ;;
        -p|--processes) actions+=(show_processes); shift ;;
        -h|--help)      help=1; shift ;;
        -l|--log)       log_path=$2; shift 2 ;;
        -e|--errors)    errors_path=$2; shift 2 ;;
        --)             shift; break ;;
    esac
done

if [[ -v errors_path ]]; then
    if [[ -v log_path && ( $log_path == "$errors_path" || $log_path -ef $errors_path ) ]]; then
        printf 'Error: stdout and stderr need different files.\n' >&2
        exit 1
    fi
    set_errors "$errors_path" || exit 1
fi

if (( parse_status != 0 || $# != 0 )); then
    printf 'Error: invalid option or argument. Use --help.\n' >&2
    exit 1
fi

if [[ -v log_path ]]; then
    set_log "$log_path" || exit 1
fi

if (( help || ${#actions[@]} == 0 )); then
    show_help
    exit $?
fi

for action in "${actions[@]}"; do
    "$action" || exit 1
done
