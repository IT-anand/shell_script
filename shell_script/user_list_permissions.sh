#!/usr/bin/env bash

echo "==================== USER AUDIT REPORT for $(hostname) ===================="
echo
printf "%-15s %-10s %-10s %-30s %-20s %-50s %-20s\n" \
"USER" "UID" "GID" "SHELL" "HOME" "GROUPS" "SUDO?"
printf '%0.s-' {1..140}; echo

# Read each user from /etc/passwd
while IFS=: read -r user _ uid gid gecos home shell; do
    
    # Skip empty user names
    [[ -z "$user" ]] && continue

    # Get groups
    groups=$(id -nG "$user" 2>/dev/null || echo "N/A")

    # Get permissions of home directory if exists
    if [[ -d "$home" ]]; then
        permissions=$(ls -ld "$home" | awk '{print $1, $3, $4}')
    else
        permissions="NO HOME DIR / N/A"
    fi

    # Check sudo access
    sudo_access="NO"
    
    # Group-based sudo check
    if echo "$groups" | grep -Eq "\b(sudo|wheel|admin)\b"; then
        sudo_access="YES (sudo group)"
    fi

    # Explicit sudo rule in /etc/sudoers
    if grep -q "^$user " /etc/sudoers 2>/dev/null; then
        sudo_access="YES (sudoers file)"
    fi

    # Check /etc/sudoers.d files
    if grep -Rqs "^$user " /etc/sudoers.d 2>/dev/null; then
        sudo_access="YES (sudoers.d)"
    fi

    # Print output in formatted table
    printf "%-15s %-10s %-10s %-30s %-20s %-50s %-20s\n" \
    "$user" "$uid" "$gid" "$shell" "$home" "$groups" "$sudo_access"

    # Print permissions under it
    echo "    → HOME DIR PERMISSIONS: $permissions"
    echo

done < /etc/passwd

echo
echo "==========================================================================="

