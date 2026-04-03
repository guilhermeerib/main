#!/bin/bash

# Create backup directory if it doesn't exist
mkdir -p /mnt/d/backup_windows

# Backup projects dir, excluding build artifacts
tar -czvf /mnt/d/backup_windows/projetos.tar.gz \
  /home/projetos
  --exclude="node_modules" \
  --exclude="vendor" \
  --exclude="dist" \
  --exclude="build" \

# Backup .ssh dir
tar -czvf /mnt/d/backup_windows/ssh.tar.gz -C /home .ssh
