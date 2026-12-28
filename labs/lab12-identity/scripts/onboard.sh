#!/usr/bin/env bash
set -Eeuo pipefail
trap 'echo "onboard.sh: error on line ${LINENO} (command: ${BASH_COMMAND})" >&2' ERR

usage() {
    cat <<'USAGE'
Usage:
  sudo ./onboard.sh <username>   Onboard a new least-privilege employee account
  ./onboard.sh -h | --help       Show this help
USAGE
}

validate_user() {
    local user="${1:-}"
    if [[ -z "$user" ]]; then
        echo "onboard.sh: give a user name, for example: sudo ./onboard.sh akenzhe" >&2
        exit 2
    fi
    if [[ ! "$user" =~ ^[a-z][a-z0-9]{2,15}$ ]]; then
        echo "onboard.sh: user name must be 3-16 lowercase letters or digits starting with a letter, got '${user}'" >&2
        exit 2
    fi
}

main() {
    if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
        usage
        exit 0
    fi

    local user="${1:-}"
    validate_user "$user"

    if [[ "$EUID" -ne 0 ]]; then
        echo "onboard.sh: onboarding requires root privileges (run with sudo)" >&2
        exit 1
    fi

    if id "$user" &>/dev/null; then
        echo "onboard.sh: account '${user}' already exists - nothing changed" >&2
        exit 3
    fi

    if ! getent group employees >/dev/null 2>&1; then
        groupadd employees
    fi

    local created=0
    on_err() {
        if [[ "$created" -eq 1 ]]; then
            echo "onboard.sh: error occurred, rolling back incomplete account '${user}'" >&2
            userdel -r "$user" 2>/dev/null || true
        fi
    }
    trap 'on_err; echo "onboard.sh: error on line ${LINENO} (command: ${BASH_COMMAND})" >&2' ERR

    useradd -m -s /bin/bash -g employees "$user"
    created=1
    chmod 750 "/home/${user}"

    if ! passwd "$user"; then
        userdel -r "$user" 2>/dev/null || true
        exit 1
    fi

    chage -d 0 "$user"
    echo "onboard.sh: account '${user}' created successfully"
}

main "$@"
