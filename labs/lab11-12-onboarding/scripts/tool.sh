#!/usr/bin/env bash
set -euo pipefail
trap 'echo "tool.sh: error on line $LINENO" >&2' ERR

usage() {
    cat <<'USAGE'
Usage:
  ./tool.sh                  Show interactive menu
  ./tool.sh disk             Show disk usage
  ./tool.sh users            Show currently logged-on users
  ./tool.sh check <user>     Show account and its groups
  sudo ./tool.sh newuser <user>  Onboard a new employee
  ./tool.sh -h               Show this help
USAGE
}

validate_user() {
    local user="${1:-}"
    local action="${2:-check}"
    if [[ -z "$user" ]]; then
        echo "tool.sh: give a user name, for example: tool.sh ${action} dabenova" >&2
        exit 2
    fi
    if [[ ! "$user" =~ ^[a-z][a-z0-9]{2,15}$ ]]; then
        echo "tool.sh: user name must be 3–16 lowercase letters or digits, got '${user}'" >&2
        exit 2
    fi
}

cmd_disk() { df -h; }
cmd_users() { who; }

cmd_check() {
    local user="${1:-}"
    validate_user "$user" "check"
    if ! id "$user" 2>/dev/null; then
        echo "tool.sh: account '${user}' does not exist"
    fi
}

cmd_newuser() {
    local user="${1:-}"
    validate_user "$user" "newuser"
    if [[ "$EUID" -ne 0 ]]; then
        echo "tool.sh: newuser requires root privileges (run with sudo)" >&2
        exit 1
    fi
    if id "$user" &>/dev/null; then
        echo "tool.sh: account '${user}' already exists - nothing changed" >&2
        exit 3
    fi
    getent group staff >/dev/null || groupadd staff
    useradd -m -s /bin/bash -G staff "$user"
    chmod 750 "/home/${user}"
    passwd "$user"
    chage -d 0 "$user"
    echo "tool.sh: account '${user}' created successfully"
}

run_menu() {
    echo "=== Admin Tool ==="
    echo "1) disk    - Disk usage"
    echo "2) users   - Who is logged on"
    echo "3) check   - Show one account and its groups"
    echo "4) newuser - Onboard a new employee"
    read -r -p "Choose entry (disk/users/check/newuser): " choice
    case "$choice" in
        disk)    cmd_disk ;;
        users)   cmd_users ;;
        check)   read -r -p "User name: " uname; cmd_check "$uname" ;;
        newuser) read -r -p "User name: " uname; cmd_newuser "$uname" ;;
        *)       echo "tool.sh: '${choice}' is not an entry. Use disk, users, check or newuser." >&2; exit 2 ;;
    esac
}

main() {
    if [[ $# -eq 0 ]]; then run_menu; exit 0; fi
    local action="${1:-}"
    local user="${2:-}"
    case "$action" in
        -h|--help) usage ;;
        disk)      cmd_disk ;;
        users)     cmd_users ;;
        check)     cmd_check "$user" ;;
        newuser)   cmd_newuser "$user" ;;
        *)         echo "tool.sh: '${action}' is not an entry. Use disk, users, check or newuser." >&2; usage >&2; exit 2 ;;
    esac
}

main "$@"
