#!/bin/bash

read -p "Enter new username: " username

sudo useradd -m -s /bin/bash "$username"

sudo passwd "$username"

sudo usermod -aG sudo "$username"

echo "$(date) - User '$username' created and added to sudo group" >> user_audit.log

echo "User '$username' created successfully!"

