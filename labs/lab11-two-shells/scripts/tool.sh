#!/usr/bin/env bash
set -Eeuo pipefail
trap 'echo "tool.sh: error on line ${LINENO} (command: ${BASH_COMMAND})" >&2' ERR

usage() {
    cat <<'USAGE'
Usage:
  ./tool.sh                     Show interactive menu
  ./tool.sh 1 | disk            Show disk space usage
  ./tool.sh 2 | files <path>    Show top 10 largest files under <path>
  ./tool.sh 3 | logs            Show last 20 journal entries
  ./tool.sh 4 | users           Show currently logged-on users/sessions
  ./tool.sh -h | --help         Show this help
USAGE
}

cmd_disk() {
    df -h
}

cmd_files() {
    local target="${1:-}"
    if [[ -z "$target" ]]; then
        echo "tool.sh: give a directory path, for example: ./tool.sh files /var/log" >&2
        exit 2
    fi
    if [[ ! -d "$target" ]]; then
        echo "tool.sh: directory '${target}' does not exist or is not a folder" >&2
        exit 2
    fi

    local out
    out="$( { find "$target" -type f -printf '%s\t%p\n' 2>/dev/null || true; } | sort -rn | awk 'NR<=10 { printf "%12s bytes  %s\n", $1, substr($0, index($0,$2)) }' )"
    if [[ -z "$out" ]]; then
        echo "tool.sh: no accessible files found under '${target}'"
    else
        echo "$out"
    fi
}

cmd_logs() {
    journalctl -n 20 --no-pager
}

cmd_users() {
    local out=""
    out="$(who 2>/dev/null || true)"
    if [[ -n "$out" ]]; then
        echo "$out"
        return 0
    fi

    if command -v loginctl >/dev/null 2>&1; then
        out="$(loginctl list-sessions --no-legend 2>/dev/null || true)"
        if [[ -n "$out" ]]; then
            echo "Active sessions (loginctl):"
            loginctl list-sessions --no-pager
            return 0
        fi
    fi

    echo "tool.sh: no interactive users currently logged on"
}

run_menu() {
    echo "=== Lab 11 Admin Tool ==="
    echo "1) disk  - Disk space usage"
    echo "2) files - Top 10 largest files by path"
    echo "3) logs  - Last 20 journal entries"
    echo "4) users - Who is logged on"
    local choice=""
    local path_arg=""
    read -r -p "Choose entry (1-4 or disk/files/logs/users): " choice
    case "${choice,,}" in
        1|disk)  cmd_disk ;;
        2|files) read -r -p "Directory path: " path_arg; cmd_files "$path_arg" ;;
        3|logs)  cmd_logs ;;
        4|users) cmd_users ;;
        *)       echo "tool.sh: '${choice}' is not a valid entry. Use 1-4 or disk, files, logs, users." >&2; exit 2 ;;
    esac
}

main() {
    if [[ $# -eq 0 ]]; then
        run_menu
        exit 0
    fi

    local action="${1:-}"
    local arg="${2:-}"
    case "${action,,}" in
        -h|--help) usage ;;
        1|disk)    cmd_disk ;;
        2|files)   cmd_files "$arg" ;;
        3|logs)    cmd_logs ;;
        4|users)   cmd_users ;;
        *)
            echo "tool.sh: '${action}' is not a valid entry. Use 1-4 or disk, files, logs, users." >&2
            usage >&2
            exit 2
            ;;
    esac
}

main "$@"
