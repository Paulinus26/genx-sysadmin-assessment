#!/usr/bin/env bash
# GenX Linux Account Utility (Legacy v1.0 - Audit & Fix Required)
# Usage: sudo ./user_manager.sh [add|delete] <username> <group> [ssh_pubkey]

ACTION="${1:-}"
USERNAME="${2:-}"
GROUP="${3:-developer}"
PUBKEY="${4:-}"

if [[ $EUID -ne 0 ]]; then
   echo "Must run as root"
   exit 1
fi

add_user() {
    if ! [[ "$USERNAME" =~ ^[a-z][a-z0-9._-]{1,30}$ ]]; then
        echo "Invalid username"
        exit 1
    fi
    groupadd -f "$GROUP"
    useradd -m -s /bin/bash -g "$GROUP" "$USERNAME"
    mkdir -p "/home/$USERNAME/.ssh"
    # BUG 1: No validation that PUBKEY is a valid OpenSSH public key
    echo "$PUBKEY" > "/home/$USERNAME/.ssh/authorized_keys"
    chmod 700 "/home/$USERNAME/.ssh"
    chmod 600 "/home/$USERNAME/.ssh/authorized_keys"
    chown -R "$USERNAME:$GROUP" "/home/$USERNAME/.ssh"
    echo "User $USERNAME added to $GROUP"
}

delete_user() {
    # BUG 2: Checks custom 'admin' group count, but never verifies effective sudoers access
    if [[ "$GROUP" == "admin" ]]; then
        ADMIN_COUNT=$(getent group admin | awk -F: '{print $4}' | tr ',' '\n' | grep -c . || true)
        if [[ "$ADMIN_COUNT" -le 1 ]]; then
            echo "Cannot remove last admin"
            exit 1
        fi
    fi

    # BUG 3: No home directory retention/archive check before deletion
    # BUG 4: Trailing '|| true' masks userdel failures (e.g., locked process or missing user)
    userdel -r "$USERNAME" 2>/dev/null || true
    echo "User $USERNAME deleted successfully"
}

case "$ACTION" in
    add) add_user ;;
    delete) delete_user ;;
    *) echo "Usage: $0 {add|delete} <username> [admin|developer] [pubkey]"; exit 1 ;;
esac
