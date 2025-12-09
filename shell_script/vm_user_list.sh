#!/usr/bin/env bash

# Simple script:

echo "===== User list for VM: $(hostname) ====="
echo

# Header
printf "%-20s %-10s %-10s %-30s %-20s\n" "USER" "UID" "GID" "HOME" "SHELL"
printf '%0.s-' {1..100}; echo

# Read Password from /etc/passwd 
while IFS=: read -r username _ uid gid gecos home shell; do
    # Skip empty username (safety)
    [[ -z "$username" ]] && continue

    printf "%-20s %-10s %-10s %-30s %-20s\n" \
        "$username" "$uid" "$gid" "$home" "$shell"

done < /etc/passwd
