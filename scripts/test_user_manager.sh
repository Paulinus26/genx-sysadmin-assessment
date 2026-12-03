#!/bin/sh
set -eu

apk add --no-cache bash openssh sudo shadow tar >/dev/null

ssh-keygen -q -t ed25519 -N "" -f /tmp/testkey
KEY="$(cat /tmp/testkey.pub)"

if bash /work/scripts/user_manager.sh add baduser developer "invalid-key" --dry-run; then
    echo "FAIL: Invalid SSH key was accepted"
    exit 1
else
    echo "PASS: Invalid SSH key rejected"
fi

bash /work/scripts/user_manager.sh add testuser developer "$KEY"

test "$(stat -c %a /home/testuser/.ssh)" = "700"
test "$(stat -c %a /home/testuser/.ssh/authorized_keys)" = "600"
echo "PASS: SSH permissions verified"

bash /work/scripts/user_manager.sh delete testuser

if id testuser >/dev/null 2>&1; then
    echo "FAIL: User still exists"
    exit 1
fi

if [ -e /home/testuser ]; then
    echo "FAIL: Original home directory remains"
    exit 1
else
    echo "PASS: Original home directory removed"
fi

if find /var/backups/offboarded-users -name "testuser-*.tar.gz" | grep -q .; then
    echo "PASS: User deleted and home directory archived"
else
    echo "FAIL: Home directory archive missing"
    exit 1
fi