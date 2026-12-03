#!/usr/bin/env bash
# GenX Linux Account Utility
#
# Usage:
#   sudo ./user_manager.sh add USER GROUP SSH_PUBLIC_KEY [--dry-run]
#   sudo ./user_manager.sh delete USER [--dry-run]

set -Eeuo pipefail

ACTION="${1:-}"
USERNAME="${2:-}"
GROUP="${3:-developer}"
PUBKEY="${4:-}"
DRY_RUN=false

for arg in "$@"; do
    if [[ "$arg" == "--dry-run" ]]; then
        DRY_RUN=true
    fi
done

log() {
    printf '[INFO] %s\n' "$1"
}

fail() {
    printf '[ERROR] %s\n' "$1" >&2
    exit 1
}

validate_username() {
    [[ "$USERNAME" =~ ^[a-z][a-z0-9._-]{1,30}$ ]] ||
        fail "Invalid username: $USERNAME"
}

require_root() {
    [[ "$EUID" -eq 0 ]] || fail "Run this script as root."
}

validate_ssh_key() {
    local key_file
    key_file="$(mktemp)"

    if ! printf '%s\n' "$PUBKEY" > "$key_file"; then
        rm -f "$key_file"
        fail "Could not write temporary SSH key file."
    fi

    if ! ssh-keygen -l -f "$key_file" >/dev/null 2>&1; then
        rm -f "$key_file"
        fail "Invalid OpenSSH public key."
    fi

    rm -f "$key_file"
}

add_user() {
    validate_username

    [[ "$GROUP" =~ ^[a-zA-Z0-9_-]+$ ]] ||
        fail "Invalid group name."

    [[ -n "$PUBKEY" ]] ||
        fail "An SSH public key is required."

    validate_ssh_key

    if id "$USERNAME" >/dev/null 2>&1; then
        fail "User already exists: $USERNAME"
    fi

    if $DRY_RUN; then
        log "DRY RUN: Would create $USERNAME in group $GROUP and install its SSH key."
        return 0
    fi

    if ! getent group "$GROUP" >/dev/null; then
        groupadd "$GROUP" ||
            fail "Could not create group $GROUP."
    fi

    useradd -m -s /bin/bash -g "$GROUP" "$USERNAME" ||
        fail "Could not create user $USERNAME."

    install -d -m 700 -o "$USERNAME" -g "$GROUP" \
        "/home/$USERNAME/.ssh"

    printf '%s\n' "$PUBKEY" > "/home/$USERNAME/.ssh/authorized_keys"
    chmod 600 "/home/$USERNAME/.ssh/authorized_keys"
    chown "$USERNAME:$GROUP" "/home/$USERNAME/.ssh/authorized_keys"

    log "Created $USERNAME in group $GROUP."
}

has_effective_sudo() {
    local user="$1"

    id -nG "$user" |
        tr ' ' '\n' |
        grep -qxE 'sudo|admin' || return 1

    sudo -l -U "$user" 2>/dev/null |
        grep -Eq '\(ALL([[:space:]]*:[[:space:]]*ALL)?\)[[:space:]]+ALL$'
}

delete_user() {
    validate_username

    id "$USERNAME" >/dev/null 2>&1 ||
        fail "User does not exist: $USERNAME"

    if has_effective_sudo "$USERNAME"; then
        local admin_count=0
        local user

        while IFS=: read -r user _; do
            if has_effective_sudo "$user"; then
                ((admin_count += 1))
            fi
        done < <(getent passwd)

        (( admin_count > 1 )) ||
            fail "Cannot remove the last user with effective sudo access."
    fi

    local home_dir
    home_dir="$(getent passwd "$USERNAME" | cut -d: -f6)"

    if $DRY_RUN; then
        log "DRY RUN: Would archive $home_dir and delete $USERNAME."
        return 0
    fi

    if [[ -n "$home_dir" && -d "$home_dir" ]]; then
        local backup_root="/var/backups/offboarded-users"
        local archive="$backup_root/${USERNAME}-$(date +%Y%m%d-%H%M%S).tar.gz"

        install -d -m 700 "$backup_root"

        tar -czf "$archive" \
            -C "$(dirname "$home_dir")" "$(basename "$home_dir")" ||
            fail "Home directory archive failed. User was not deleted."

        log "Archived home directory to $archive."
    fi

    userdel -r "$USERNAME" ||
        fail "Account deletion failed for $USERNAME."

    log "Deleted account $USERNAME and removed its original home directory."
}

require_root

case "$ACTION" in
    add)
        add_user
        ;;
    delete)
        delete_user
        ;;
    *)
        fail "Usage: $0 add USER GROUP SSH_PUBLIC_KEY [--dry-run] | delete USER [--dry-run]"
        ;;
esac
