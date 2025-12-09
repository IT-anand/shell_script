# User Audit Shell Script

This repository contains a shell script to:

- Audit users across multiple Linux VMs over SSH
- Collect username, UID/GID, groups, sudo access, shell, and home directory
- Generate a consolidated CSV report
- Optionally delete selected users safely (with confirmation)
- Log all actions for audit purposes

## Usage

```bash
chmod +x user_audit.sh

# Run audit on hosts from file
./user_audit.sh -f hosts.txt

# Run audit on specific hosts
./user_audit.sh 10.0.0.1 10.0.0.2

# Delete user (with confirmation)
./user_audit.sh --delete --vm 10.0.0.5 --user testuser --remove-home
