#!/usr/bin/env bash

set -euo pipefail

LOG_FILE="/var/log/user_audit.log"

# ----------------- LOG SETUP ------------------
init_log_file() {
    if ! touch "$LOG_FILE" &>/dev/null; then
        LOG_FILE="./user_audit.log"
        touch "$LOG_FILE"
    fi
}

log_msg() {
    local level="$1"
    local msg="$2"
    local ts
    ts="$(date +"%Y-%m-%d %H:%M:%S")"
    echo "[$ts] [$level] $msg" | tee -a "$LOG_FILE"
}

# ----------------- ROOT CHECK -----------------
require_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo "❌ Please run as root (sudo $0)"
        exit 1
    fi
}

# ----------------- SUDO CHECK -----------------
has_sudo() {
    local user="$1"

    if id -nG "$user" 2>/dev/null | grep -Eq '\b(sudo|wheel|admin)\b'; then
        echo "YES (group)"
        return
    fi

    if grep -q "^$user " /etc/sudoers 2>/dev/null; then
        echo "YES (/etc/sudoers)"
        return
    fi

    if grep -Rqs "^$user " /etc/sudoers.d 2>/dev/null; then
        echo "YES (/etc/sudoers.d)"
        return
    fi

    echo "NO"
}

# ----------------- POINT 1 + 2: LIST USERS -----------------
list_users() {
    echo "================ USER AUDIT REPORT for $(hostname) ================"
    echo
    printf "%-15s %-10s %-10s %-20s %-30s %-40s %-20s\n" \
    "USER" "UID" "GID" "SHELL" "HOME" "GROUPS" "SUDO?"

    printf '%0.s-' {1..150}; echo

    while IFS=: read -r user _ uid gid gecos home shell; do
        [[ -z "$user" ]] && continue

        groups=$(id -nG "$user" 2>/dev/null || echo "N/A")
        sudo_info=$(has_sudo "$user")

        if [[ -d "$home" ]]; then
            permissions=$(ls -ld "$home" | awk '{print $1, $3, $4}')
        else
            permissions="NO HOME DIR"
        fi

        printf "%-15s %-10s %-10s %-20s %-30s %-40s %-20s\n" \
        "$user" "$uid" "$gid" "$shell" "$home" "$groups" "$sudo_info"

        echo "    → HOME PERMISSIONS: $permissions"
        echo

    done < /etc/passwd

    echo "==================================================================="

    log_msg "INFO" "User audit completed on $(hostname)"
}

# ----------------- POINT 3: DELETE USER -----------------
delete_user() {
    local user="$1"

    if ! getent passwd "$user" >/dev/null; then
        echo "❌ User '$user' not found"
        log_msg "WARN" "Attempted delete on non-existing user '$user'"
        return
    fi

    echo
    echo "⚠ WARNING: User '$user' will be permanently deleted!"
    read -r -p "Type username again to confirm: " confirm_name

    if [[ "$confirm_name" != "$user" ]]; then
        echo "❌ Username mismatch. Deletion cancelled."
        log_msg "INFO" "Deletion cancelled due to mismatch for '$user'"
        return
    fi

    read -r -p "Are you SURE? (yes/no): " yn
    case "$yn" in
        yes|y|Y)
            if userdel -r "$user"; then
                echo "✅ User '$user' deleted."
                log_msg "INFO" "User '$user' deleted successfully"
            else
                echo "❌ Failed to delete user."
                log_msg "ERROR" "Delete failed for '$user'"
            fi
            ;;
        *)
            echo "❌ Deletion cancelled."
            log_msg "INFO" "User deletion cancelled by operator"
            ;;
    esac
}

# ----------------- HELP -----------------
usage() {
    cat <<EOF
USAGE:
  sudo $0              → Show audit and interactive delete option
  sudo $0 --delete USER → Delete specific user directly

LOG FILE:
  $LOG_FILE
EOF
}

# ----------------- MAIN -----------------
main() {
    require_root
    init_log_file

    delete_target=""

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --delete)
                shift
                delete_target="$1"
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                echo "Unknown option: $1"
                usage
                exit 1
                ;;
        esac
    done

    list_users

    if [[ -n "$delete_target" ]]; then
        delete_user "$delete_target"
        exit 0
    fi

    read -r -p "Do you want to delete a user? (y/N): " ans
    case "$ans" in
        y|Y|yes)
            read -r -p "Enter the username: " u
            delete_user "$u"
            ;;
        *)
            echo "No deletion performed."
            ;;
    esac
}

main "$@"

